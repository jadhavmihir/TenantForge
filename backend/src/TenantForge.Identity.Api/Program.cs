using System.Data;
using Dapper;
using Microsoft.Data.SqlClient;

var builder = WebApplication.CreateBuilder(args);

var app = builder.Build();

app.MapGet("'/health", () => Results.Ok(new { status = "ok" }));

app.MapGet("/health/db", async (IConfiguration config) =>
{
    var connectionString = config["ConnectionStrings:Identity"];

    await using var connection = new SqlConnection(connectionString);
    await connection.OpenAsync();

    await using var command = new SqlCommand("Select SUSER_SNAME()", connection);
    var login = (string?)await command.ExecuteScalarAsync();

    return Results.Ok(new { connectedAs = login });
});

app.MapPost("/tenants", async (CreateTenantRequest request, IConfiguration config) =>
{
    await using var connection = new SqlConnection(config["ConnectionStrings:Identity"]);

    var tenant = await connection.QuerySingleAsync<TenantRow>(
        "iam.Tenant_Create",
        new { request.Slug, request.Name },
        commandType: CommandType.StoredProcedure
     );

    return Results.Created($"/tenants/{tenant.PublicId}",
            new { tenant.PublicId, tenant.Slug, tenant.Name }
        );
});

app.Run();


record CreateTenantRequest(string Slug, string Name);

record TenantRow(int TenantId, Guid PublicId, string Slug, string Name, int PoolId, string ConnectionAlias);