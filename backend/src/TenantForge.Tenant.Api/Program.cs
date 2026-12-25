using TenantForge.Common.Data;
using TenantForge.Common.Interface;
using TenantForge.Tenant.Api.Exceptions;
using TenantForge.Tenant.Api.Health;
using TenantForge.Tenant.Api.Interface;
using TenantForge.Tenant.Api.Repository;
using Microsoft.AspNetCore.Diagnostics.HealthChecks;
using TenantForge.Tenant.Api.Health;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllers();
builder.Services.AddProblemDetails();
builder.Services.AddExceptionHandler<GlobalExceptionHandler>();
builder.Services.AddSingleton<IDbConnectionFactory, SqlConnectionFactory>();
builder.Services.AddScoped<ITenantRepository, TenantRepository>();
builder.Services.AddHealthChecks()
    .AddCheck<DatabaseHealthCheck>("database", tags: new[] {"ready"});

var app = builder.Build();

app.UseExceptionHandler();

//app.MapGet("/health", () => Results.Ok(new { status = "ok" }));
//app.MapHealthChecks("/health");

app.MapHealthChecks("/health", new HealthCheckOptions
{
    Predicate = _ => false
});

app.MapHealthChecks("/health/ready", new HealthCheckOptions
{
    Predicate = check => check.Tags.Contains("ready")
});

app.MapControllers();

app.Run();




//app.MapGet("/health/db", async (IConfiguration config) =>
//{
//    var connectionString = config["ConnectionStrings:Identity"];

//    await using var connection = new SqlConnection(connectionString);
//    await connection.OpenAsync();

//    await using var command = new SqlCommand("Select SUSER_SNAME()", connection);
//    var login = (string?)await command.ExecuteScalarAsync();

//    return Results.Ok(new { connectedAs = login });
//});

//app.MapPost("/tenants", async (CreateTenantRequest request, IConfiguration config) =>
//{
//    await using var connection = new SqlConnection(config["ConnectionStrings:Identity"]);

//    var tenant = await connection.QuerySingleAsync<TenantRow>(
//        "iam.Tenant_Create",
//        new { request.Slug, request.Name },
//        commandType: CommandType.StoredProcedure
//     );

//    return Results.Created($"/tenants/{tenant.PublicId}",
//            new { tenant.PublicId, tenant.Slug, tenant.Name }
//        );
//});

