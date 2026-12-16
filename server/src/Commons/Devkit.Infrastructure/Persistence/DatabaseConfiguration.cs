using MySql.Data.MySqlClient;
using Microsoft.Extensions.Configuration;

namespace Devkit.Infrastructure.Persistence;

public static class DatabaseConfiguration
{
    public const string FileName = "database.json";
    public const string FileEnvironmentVariable = "DEVKIT_DATABASE_CONFIG_FILE";
    public const string ConnectionName = "Devkit";

    /// <summary>
    /// �������ݿ������ļ�
    /// </summary>
    public static IConfigurationBuilder AddDatabaseConfiguration(this IConfigurationBuilder builder,
        string[] args, string? defaultDirectory = null, string? externalFile = null)
    {
        // Database settings have one file entry point for hosts and EF factories.
        builder.AddJsonFile(Path.Combine(defaultDirectory ?? AppContext.BaseDirectory, FileName),
            optional: false, reloadOnChange: false);

        var path = externalFile ?? Environment.GetEnvironmentVariable(FileEnvironmentVariable);
        if (!string.IsNullOrWhiteSpace(path))
            builder.AddJsonFile(Path.GetFullPath(path), optional: false, reloadOnChange: false);

        return builder.AddEnvironmentVariables().AddCommandLine(args);
    }

    public static string GetConnectionString(IConfiguration configuration)
    {
        var selected = configuration.GetConnectionString(ConnectionName);
        if (string.IsNullOrWhiteSpace(selected))
            throw new InvalidOperationException($"ConnectionStrings:{ConnectionName} is required.");

        MySqlConnectionStringBuilder connection;
        try { connection = new MySqlConnectionStringBuilder(selected); }
        catch (Exception exception) when (exception is ArgumentException or FormatException or OverflowException)
        {
            throw new InvalidOperationException($"ConnectionStrings:{ConnectionName} must be a valid MySQL connection string.");
        }
        if (!connection.ContainsKey("server") || string.IsNullOrWhiteSpace(connection.Server) || string.IsNullOrWhiteSpace(connection.Database))
            throw new InvalidOperationException($"ConnectionStrings:{ConnectionName} must specify Server and Database.");
        // MySql.Data can select latin1 for parameters even when the database uses utf8mb4.
        connection.CharacterSet = "utf8mb4";
        return connection.ConnectionString;
    }

    public static string GetDesignTimeConnectionString(string[] args)
    {
        using var configuration = new ConfigurationManager();
        configuration.AddDatabaseConfiguration(args);
        return GetConnectionString(configuration);
    }

}
