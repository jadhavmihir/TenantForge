using Microsoft.Data.SqlClient;

namespace TenantForge.Common.Interface;

public interface IDbConnectionFactory
{
    SqlConnection Create();
}