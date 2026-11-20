namespace TenantForge.Tenant.Api.Exceptions;

public sealed class DuplicateSlugException : Exception
{
    public string Slug { get; }

    public DuplicateSlugException(string slug, Exception inner) 
        : base($"The tenant slug '{slug}' is already taken.", inner)
    {
        Slug = slug;
    }
}