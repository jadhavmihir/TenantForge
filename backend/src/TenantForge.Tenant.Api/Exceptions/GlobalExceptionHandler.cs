using Microsoft.AspNetCore.Diagnostics;
using Microsoft.AspNetCore.Mvc;

namespace TenantForge.Tenant.Api.Exceptions;

public sealed class GlobalExceptionHandler : IExceptionHandler
{
    private readonly IProblemDetailsService _problemDetailsService;
    private readonly ILogger<GlobalExceptionHandler> _logger;

    public GlobalExceptionHandler(
        IProblemDetailsService problemDetailsService,
        ILogger<GlobalExceptionHandler> logger)
    {
        _problemDetailsService = problemDetailsService;
        _logger = logger;
    }

    public async ValueTask<bool> TryHandleAsync(
        HttpContext httpContext,
        Exception exception,
        CancellationToken cancellationToken)
    {
        ProblemDetails? problem = exception switch
        {
            DuplicateSlugException ex => new ProblemDetails
            {
                Status = StatusCodes.Status409Conflict,
                Title = "Tenant SLug Already Exists!",
                Detail = ex.Message
            },

            NoPoolCapacityException ex => new ProblemDetails
            {
                Status = StatusCodes.Status503ServiceUnavailable,
                Title = "No Capacity Available Right now.",
                Detail = ex.Message
            },

            _ => null
        };

        if(problem is null)
        {
            return false;
        }

        _logger.LogWarning(exception, "Handled {ExceptionType} on {Path}",
            exception.GetType().Name, httpContext.Request.Path);

        httpContext.Response.StatusCode = problem.Status!.Value;

        return await _problemDetailsService.TryWriteAsync(new ProblemDetailsContext
        {
            HttpContext = httpContext,
            ProblemDetails = problem,
            Exception = exception
        });
    }
}