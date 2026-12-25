using System.ComponentModel.DataAnnotations;

namespace TenantForge.Tenant.Api.DTO;

public sealed record CreateTenantRequestDTO(
    [Required(ErrorMessage = "Slug is required.")]
    [StringLength(63, MinimumLength = 3, ErrorMessage = "Slug must be 3 to 63 characters long.")]
    [RegularExpression(@"^[a-z0-9-]+\z", ErrorMessage = "Slug can only contain lowercase letters, digits and hyphens.")]
        string Slug,

    [Required(ErrorMessage = "Name is required.")]
    [StringLength(200, ErrorMessage = "Name can be at most 200 characters long.")]
        string Name
    );
