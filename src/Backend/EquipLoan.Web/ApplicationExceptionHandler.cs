using Microsoft.AspNetCore.Diagnostics;
using EquipLoan.Application;
using EquipLoan.Core;

namespace EquipLoan.Web;

/// <summary>Maps expected failures to RFC 9457 responses. Anything else stays a 500 without details.</summary>
public sealed class ApplicationExceptionHandler(IProblemDetailsService problemDetails) : IExceptionHandler
{
    public async ValueTask<bool> TryHandleAsync(HttpContext context, Exception exception, CancellationToken cancellationToken)
    {
        int? status = exception switch
        {
            EntityNotFoundException => StatusCodes.Status404NotFound,
            BusinessRuleException => StatusCodes.Status409Conflict,
            StaleVersionException => StatusCodes.Status412PreconditionFailed,
            _ => null,
        };
        if (status is null)
        {
            return false;
        }

        context.Response.StatusCode = status.Value;
        return await problemDetails.TryWriteAsync(new()
        {
            HttpContext = context,
            ProblemDetails = { Status = status, Detail = exception.Message },
        });
    }
}
