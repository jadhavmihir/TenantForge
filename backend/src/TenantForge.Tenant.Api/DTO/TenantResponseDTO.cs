namespace TenantForge.Tenant.Api.DTO;
public sealed record TenantResponseDTO
(
    Guid PublicId,
    string Slug,
    string Name
);