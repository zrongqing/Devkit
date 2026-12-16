using Devkit.Application.Domain.Navigation;
using Devkit.Application.Infrastructure.Persistence;
using Devkit.Business.Application.CodeSystem;
using Devkit.Business.Domain.CodeSystem;
using Devkit.Business.Infrastructure.CodeSystem;
using Devkit.Business.Infrastructure.Persistence;
using Devkit.Infrastructure.Persistence;
using MySql.Data.MySqlClient;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Configuration;
using Xunit;

namespace Devkit.Server.Api.IntegrationTests;

public sealed class MySqlFactAttribute : FactAttribute
{
    public MySqlFactAttribute()
    {
        if (string.IsNullOrWhiteSpace(Environment.GetEnvironmentVariable("DEVKIT_TEST_MYSQL")))
            Skip = "Set DEVKIT_TEST_MYSQL to a dedicated empty devkit_test_* database.";
    }
}

public sealed class MySqlPersistenceTests
{
    [MySqlFact]
    public async Task Direct_sql_concurrent_first_period_publish_replay_and_atomic_rollback()
    {
        var connection = new MySqlConnectionStringBuilder(Environment.GetEnvironmentVariable("DEVKIT_TEST_MYSQL"));
        Assert.StartsWith("devkit_test_", connection.Database, StringComparison.Ordinal);
        connection.MaximumPoolSize = 30;
        using var configuration = new ConfigurationManager();
        configuration["ConnectionStrings:Devkit"] = connection.ConnectionString;
        connection.ConnectionString = DatabaseConfiguration.GetConnectionString(configuration);
        await using var sql = new MySqlConnection(connection.ConnectionString);
        await sql.OpenAsync();
        await using var schema = sql.CreateCommand();
        schema.CommandText = "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE()";
        Assert.Equal(0L, Convert.ToInt64(await schema.ExecuteScalarAsync()));
        schema.CommandText = await File.ReadAllTextAsync(Path.Combine(AppContext.BaseDirectory, "Initialize-MySql.sql"));
        await schema.ExecuteNonQueryAsync();

        await using (var identity = new ApplicationDbContext(new DbContextOptionsBuilder<ApplicationDbContext>()
            .UseMySQL(connection.ConnectionString).Options))
        {
            const string title = "首页📦";
            identity.Add(new WebMenu { MenuCode = "home", Title = title, CreatedAtUtc = DateTime.UtcNow, UpdatedAtUtc = DateTime.UtcNow });
            await identity.SaveChangesAsync();
            Assert.Equal(title, await identity.Set<WebMenu>().AsNoTracking()
                .Where(menu => menu.MenuCode == "home").Select(menu => menu.Title).SingleAsync());
        }

        var services = new ServiceCollection();
        var fault = new FailAfterWrite();
        services.AddDbContext<BusinessDbContext>(options => options.UseMySQL(connection.ConnectionString, o => o.EnableRetryOnFailure(6, TimeSpan.FromSeconds(5), [1205, 1213])).AddInterceptors(fault));
        await using var provider = services.BuildServiceProvider();
        await using var scope = provider.CreateAsyncScope();
        var db = scope.ServiceProvider.GetRequiredService<BusinessDbContext>();
        var ledger = new CodeLedger(provider.GetRequiredService<IServiceScopeFactory>(), TimeProvider.System);
        var actor = Guid.NewGuid();
        const string key = "wms.receipt";
        var scenario = new CodeScenario(key, "wms", "入库单");
        var rule = await ledger.CreateAsync(scenario, "入库", CodeSystemTests.Simple(4), actor, false, default);
        await ledger.ChangeAsync(rule.Id, ["wms"], 1, "publish", null, "首发", actor, default);
        Task<CodeIssue> Issue(Guid req, Guid obj) => ledger.IssueAsync(key, "wms", req, obj, actor, default);
        var issued = await Task.WhenAll(Enumerable.Range(0, 100).Select(_ => Issue(Guid.NewGuid(), Guid.NewGuid())));
        Assert.Equal(Enumerable.Range(1, 100).Select(x => (long)x), issued.Select(x => x.SequenceValue).Order());
        Assert.Equal(100, issued.Select(x => x.Code).Distinct().Count());
        var (request, obj) = (Guid.NewGuid(), Guid.NewGuid());
        var replays = await Task.WhenAll(Enumerable.Range(0, 6).Select(_ => Issue(request, obj)));
        Assert.Single(replays.Select(x => x.Id).Distinct());
        await ledger.ChangeAsync(rule.Id, ["wms"], 2, "save_draft", CodeSystemTests.Simple(5), null, actor, default);
        var release = ledger.ChangeAsync(rule.Id, ["wms"], 3, "publish", null, "扩位", actor, default);
        var concurrent = Issue(Guid.NewGuid(), Guid.NewGuid());
        await Task.WhenAll(release, concurrent);
        var concurrentIssue = await concurrent;
        Assert.Equal(concurrentIssue.VersionNo == 1 ? "0102" : "00102", concurrentIssue.Code);
        fault.Armed = true;
        var req = Guid.NewGuid(); var id = Guid.NewGuid();
        await Assert.ThrowsAsync<InjectedFailure>(() => Issue(req, id));
        Assert.Equal(102, (await db.Set<CodeCounter>().AsNoTracking().SingleAsync()).LastValue);
        Assert.False(await db.Set<CodeIssue>().AnyAsync(x => x.RequestId == req));
        Assert.Equal("00103", (await Issue(req, id)).Code);
        Assert.Equal(103, await db.Set<CodeIssue>().CountAsync());
    }

    private sealed class InjectedFailure : Exception;
    private sealed class FailAfterWrite : SaveChangesInterceptor
    {
        public bool Armed { get; set; }
        public override ValueTask<int> SavedChangesAsync(SaveChangesCompletedEventData eventData, int result, CancellationToken ct = default)
        {
            if (!Armed) return ValueTask.FromResult(result);
            Armed = false;
            throw new InjectedFailure();
        }
    }
}
