namespace TenantForge.Tenant.Api.Exceptions;

public sealed class NoPoolCapacityException : Exception
{
    public NoPoolCapacityException(Exception inner)
        : base("No database pool has room for a new tenant.", inner)
    {
    }
}