using System.Data;
using Dapper;
using TenantForge.Common.Interface;
using TenantForge.Tenant.Api.Data;
using TenantForge.Tenant.Api.Interface;
using TenantForge.Tenant.Api.Exceptions;
using Microsoft.Data.SqlClient;

namespace TenantForge.Tenant.Api.Repository;

public sealed class TenantRepository : ITenantRepository
{
    private const string SpTenantCreate = "iam.Tenant_Create";
    private const string SpTenantGetByPublicId = "iam.Tenant_GetByPublicId";

    private readonly IDbConnectionFactory _connectionFactory;

    public TenantRepository(IDbConnectionFactory connectionFactory)
    {
        _connectionFactory = connectionFactory;
    }

    public async Task<TenantRow> CreateAsync(string slug, string name)
    {
        await using var connection = _connectionFactory.Create();

        try
        {
            return await connection.QuerySingleAsync<TenantRow>(
            SpTenantCreate,
            new { Slug = slug, Name = name },
            commandType: CommandType.StoredProcedure);
        }
        catch (SqlException ex) when (ex.Number is 2627 or 2601)
        {
            throw new DuplicateSlugException(slug, ex);
        }
        catch (SqlException ex) when (ex.Number == 50001)
        {
            throw new NoPoolCapacityException(ex);
        }
        
    }

    public async Task<TenantRow?> GetByPublicIdAsync(Guid publicId)
    {
        await using var connection = _connectionFactory.Create();

        return await connection.QuerySingleOrDefaultAsync<TenantRow>(
            SpTenantGetByPublicId,
            new { PublicId = publicId },
            commandType: CommandType.StoredProcedure);
    }
}