using Devkit.Infrastructure.Persistence;
using Devkit.Business.Infrastructure.Configuration;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Design;

namespace Devkit.Business.Infrastructure.Persistence;

public sealed class BusinessDbContextFactory : IDesignTimeDbContextFactory<BusinessDbContext>
{
    public BusinessDbContext CreateDbContext(string[] args)
    {
        var connectionString = DatabaseConfiguration.GetDesignTimeConnectionString(args);
        var optionsBuilder = new DbContextOptionsBuilder<BusinessDbContext>()
            .UseMySQL(connectionString, mysql => mysql.EnableRetryOnFailure());
        return new BusinessDbContext(optionsBuilder.Options);
    }
}
