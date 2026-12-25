using Microsoft.AspNetCore.Mvc;
using TenantForge.Tenant.Api.DTO;
using TenantForge.Tenant.Api.Interface;

namespace TenantForge.Tenant.Api.Controllers;

[ApiController]
[Route("tenants")]
public class TenantsController : ControllerBase
{
    private readonly ITenantRepository _tenantRepository;

    public TenantsController(ITenantRepository tenantRepository)
    {
        this._tenantRepository = tenantRepository;
    }

    [HttpPost]
    public async Task<ActionResult<TenantResponseDTO>> Create(CreateTenantRequestDTO reqDTO)
    {
        var tenant = await _tenantRepository.CreateAsync(reqDTO.Slug, reqDTO.Name);

        var response = new TenantResponseDTO(tenant.PublicId, tenant.Slug, tenant.Name);

        return Created($"/tenants/{response.PublicId}", response);
    }

    [HttpGet("{publicId:guid}")]
    public async Task<ActionResult<TenantResponseDTO>> GetByPublicId(Guid publicId)
    {
        var tenant = await _tenantRepository.GetByPublicIdAsync(publicId);

        if(tenant is null)
        {
            return NotFound();
        }

        var response = new TenantResponseDTO(tenant.PublicId, tenant.Slug, tenant.Name);

        return Ok(response);
    }
}