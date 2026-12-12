using System.Data;
using Devkit.Application.Application.Authorization;
using Devkit.Application.Application.Navigation;
using Devkit.Application.Domain.Settings;
using Devkit.Application.Infrastructure.Configuration;
using Devkit.Application.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;

namespace Devkit.Application.Infrastructure.Identity;

public sealed class SystemInitialization(ApplicationDbContext db, WebMenuService menus)
{
    public async Task InitializeAsync(AuthorizationSubject actor, CancellationToken ct)
    {
        if (!actor.Administrator) throw new IdentityException(403, "forbidden", "仅管理员可初始化系统。");

        await db.Database.CreateExecutionStrategy().ExecuteAsync(async token =>
        {
            db.ChangeTracker.Clear();
            await using var transaction = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable, token);
            if (!await db.Set<SystemSettings>().AnyAsync(token)) db.Add(new SystemSettings());
            await IdentityDataSeeder.SeedAsync(db, new BootstrapAccountOptions { Enabled = false }, token);
            await transaction.CommitAsync(token);
        }, ct);

        await menus.InitializeAsync(ct);
    }
}
