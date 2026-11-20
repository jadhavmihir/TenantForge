namespace TenantForge.Tenant.Api.DTO;

public sealed record CreateTenantRequestDTO(
    string Slug,
    string Name
    );
