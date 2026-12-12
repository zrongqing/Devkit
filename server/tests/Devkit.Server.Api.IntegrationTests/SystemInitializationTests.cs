using System.Net;
using System.Net.Http.Json;
using Devkit.Application.Domain.Navigation;
using Devkit.Application.Domain.Settings;
using Devkit.Application.Infrastructure.Persistence;
using Devkit.FileStorage.Domain.Files;
using Devkit.FileStorage.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Xunit;
using static Devkit.Server.Api.IntegrationTests.WorkspaceTestSupport;

namespace Devkit.Server.Api.IntegrationTests;

public sealed class SystemInitializationTests
{
    private const string IdentityInitialization = "/api/v1/identity/initialization";
    private const string FileInitialization = "/api/v1/storage/initialization";

    [Fact]
    public async Task Public_probes_route_to_each_service_and_hide_dependency_details()
    {
        using var factory = new DevkitApiFactory();
        using var gateway = factory.CreateClient();
        foreach (var path in new[] { "/api/v1/identity/health/ready", "/api/v1/storage/health/ready", "/api/v1/system/health/ready" })
        {
            using var response = await gateway.GetAsync(path);
            Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
            Assert.True(response.Headers.CacheControl?.NoStore);
        }

        factory.IdentityOverride = (_, _) => Task.FromResult(new HttpResponseMessage(HttpStatusCode.ServiceUnavailable)
        {
            Content = new StringContent("private dependency details")
        });
        foreach (var path in new[] { "/api/v1/storage/health/ready", "/api/v1/system/health/ready" })
        {
            using var response = await gateway.GetAsync(path);
            await Problem(response, HttpStatusCode.ServiceUnavailable, "service_not_ready");
            Assert.DoesNotContain("private dependency details", await response.Content.ReadAsStringAsync());
        }
    }

    [Fact]
    public async Task Initialization_requires_an_administrator_on_both_services()
    {
        using var factory = new DevkitApiFactory();
        using var gateway = factory.CreateClient();
        var paths = new[] { IdentityInitialization, FileInitialization };
        foreach (var path in paths)
            Assert.Equal(HttpStatusCode.Unauthorized, (await gateway.PostAsync(path, null)).StatusCode);

        using var registration = await gateway.PostAsJsonAsync("/api/v1/auth/register", new
        {
            userName = "operator", email = "operator@example.test", password = "OperatorPassword123"
        });
        Assert.Equal(HttpStatusCode.Created, registration.StatusCode);
        await Login(gateway, "operator", "OperatorPassword123");

        foreach (var path in paths)
            await Problem(await gateway.PostAsync(path, null), HttpStatusCode.Forbidden, "forbidden");

        using var scope = factory.FileServices.CreateScope();
        Assert.False(await scope.ServiceProvider.GetRequiredService<FileStorageDbContext>().Set<StorageLocation>().AnyAsync());
    }

    [Fact]
    public async Task Concurrent_initialization_repairs_missing_defaults_and_preserves_existing_configuration()
    {
        using var factory = new DevkitApiFactory(bootstrapEnabled: true);
        using var gateway = factory.CreateClient();
        await Login(gateway, "bootstrap-admin", "BootstrapPassword123");
        using var identityScope = factory.IdentityServices.CreateScope();
        var identity = identityScope.ServiceProvider.GetRequiredService<ApplicationDbContext>();
        await identity.Set<SystemSettings>().ExecuteDeleteAsync();
        await identity.Roles.Where(role => role.NormalizedName == "USER")
            .ExecuteUpdateAsync(update => update.SetProperty(role => role.IsDeleted, true));
        await identity.Set<WebMenu>().Where(menu => menu.MenuCode == "home")
            .ExecuteUpdateAsync(update => update.SetProperty(menu => menu.Title, "自定义首页"));
        await identity.Set<WebMenu>().Where(menu => menu.MenuCode == "system.coderules")
            .ExecuteUpdateAsync(update => update.SetProperty(menu => menu.IsDeleted, true));

        var responses = await Task.WhenAll(new[] { IdentityInitialization, FileInitialization, IdentityInitialization, FileInitialization }
            .Select(path => gateway.PostAsync(path, null)));
        foreach (var response in responses)
        {
            using (response) Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
        }

        Assert.Equal(new[] { "Administrator", "User" }, await identity.Roles.Select(role => role.Name).OrderBy(name => name).ToArrayAsync());
        Assert.Equal("bootstrap-admin", await identity.Users.Select(user => user.UserName).SingleAsync());
        Assert.Equal("自定义首页", await identity.Set<WebMenu>().Where(menu => menu.MenuCode == "home").Select(menu => menu.Title).SingleAsync());
        Assert.True(await identity.Set<WebMenu>().AnyAsync(menu => menu.MenuCode == "system.coderules"));
        Assert.Null((await identity.Set<SystemSettings>().AsNoTracking().SingleAsync()).TimeZone);
        await identity.Set<SystemSettings>().ExecuteUpdateAsync(update => update.SetProperty(settings => settings.TimeZone, "UTC"));
        Assert.Equal(HttpStatusCode.NoContent, (await gateway.PostAsync(IdentityInitialization, null)).StatusCode);
        Assert.Equal("UTC", (await identity.Set<SystemSettings>().AsNoTracking().SingleAsync()).TimeZone);

        using var filesScope = factory.FileServices.CreateScope();
        var files = filesScope.ServiceProvider.GetRequiredService<FileStorageDbContext>();
        var location = await files.Set<StorageLocation>().SingleAsync();
        Assert.True(location.Writable);
        Assert.Equal(Path.Combine(factory.DataRoot, "storage"), location.RootPath);
        location.Name = "自定义存储";
        await files.SaveChangesAsync();
        Assert.Equal(HttpStatusCode.NoContent, (await gateway.PostAsync(FileInitialization, null)).StatusCode);
        Assert.Equal("自定义存储", await files.Set<StorageLocation>().Select(storage => storage.Name).SingleAsync());
    }

    [Fact]
    public async Task Storage_reports_an_unusable_directory_and_can_be_retried_after_repair()
    {
        using var factory = new DevkitApiFactory(builtInAdmin: true);
        using var gateway = factory.CreateClient();
        await Login(gateway);
        var root = Path.Combine(factory.DataRoot, "storage");
        await File.WriteAllTextAsync(root, "test fixture occupying the directory path");
        var failure = await gateway.PostAsync(FileInitialization, null);
        await Problem(failure, HttpStatusCode.Conflict, "storage_unavailable");
        Assert.DoesNotContain(root, await failure.Content.ReadAsStringAsync());
        File.Delete(root);

        Assert.Equal(HttpStatusCode.NoContent, (await gateway.PostAsync(FileInitialization, null)).StatusCode);
        Assert.True(Directory.Exists(Path.Combine(root, "files")));
    }
}
