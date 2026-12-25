using TenantForge.Tenant.Api.Data;

namespace TenantForge.Tenant.Api.Interface;

public interface ITenantRepository
{
    Task<TenantRow> CreateAsync(string slug, string name);
    Task<TenantRow?> GetByPublicIdAsync(Guid publicId);
}