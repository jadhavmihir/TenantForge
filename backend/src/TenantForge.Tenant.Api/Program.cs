using TenantForge.Common.Data;
using TenantForge.Common.Interface;
using TenantForge.Tenant.Api.Exceptions;
using TenantForge.Tenant.Api.Interface;
using TenantForge.Tenant.Api.Repository;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllers();
builder.Services.AddProblemDetails();
builder.Services.AddExceptionHandler<GlobalExceptionHandler>();
builder.Services.AddControllers();
builder.Services.AddSingleton<IDbConnectionFactory, SqlConnectionFactory>();
builder.Services.AddScoped<ITenantRepository, TenantRepository>();

var app = builder.Build();

app.UseExceptionHandler();

app.MapGet("/health", () => Results.Ok(new { status = "ok" }));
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

