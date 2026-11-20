namespace TenantForge.Tenant.Api.Data
{
    public sealed record TenantRow(
        int TenantId,
        Guid PublicId,
        string Slug,
        string Name,
        int PoolId,
        string ConnectionAlias
     );
}
