using Microsoft.Data.SqlClient;
using Microsoft.Extensions.Configuration;
using TenantForge.Common.Interface;

namespace TenantForge.Common.Data;

public sealed class SqlConnectionFactory : IDbConnectionFactory
{
    private readonly string _connectionString;

    public SqlConnectionFactory(IConfiguration configuration)
    {
        _connectionString = configuration.GetConnectionString("Identity")
            ?? throw new InvalidOperationException("ConnectionStrings:Identity is missing.");
    }

    public SqlConnection Create() => new SqlConnection(_connectionString);
}
