using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Diagnostics.HealthChecks;

namespace Devkit.Infrastructure.Persistence;

public sealed class MySqlHealthCheck<TContext>(IServiceScopeFactory scopes) : IHealthCheck where TContext : DbContext
{
    public async Task<HealthCheckResult> CheckHealthAsync(HealthCheckContext context, CancellationToken cancellationToken = default)
    {
        try
        {
            await using var scope = scopes.CreateAsyncScope();
            var db = scope.ServiceProvider.GetRequiredService<TContext>();
            return await db.Database.CanConnectAsync(cancellationToken)
                ? HealthCheckResult.Healthy("MySQL is reachable")
                : HealthCheckResult.Unhealthy("MySQL is unreachable");
        }
        catch (Exception exception)
        {
            return HealthCheckResult.Unhealthy("MySQL health check failed", exception);
        }
    }
}
