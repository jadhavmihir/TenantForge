using System.Data;
using Dapper;
using TenantForge.Common.Interface;
using TenantForge.Tenant.Api.Data;
using TenantForge.Tenant.Api.Interface;

namespace TenantForge.Tenant.Api.Repository;

public sealed class TenantRepository : ITenantRepository
{
    private const string SpTenantCreate = "iam.Tenant_Create";

    private readonly IDbConnectionFactory _connectionFactory;

    public TenantRepository(IDbConnectionFactory connectionFactory)
    {
        _connectionFactory = connectionFactory;
    }

    public async Task<TenantRow> CreateAsync(string slug, string name)
    {
        await using var connection = _connectionFactory.Create();

        return await connection.QuerySingleAsync<TenantRow>(
            SpTenantCreate,
            new { Slug = slug, Name = name },
            commandType: CommandType.StoredProcedure);
    }
}