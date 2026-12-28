using System.Security.Claims;
using EquipLoan.Application;

namespace EquipLoan.Web;

public static class Roles
{
    public const string Staff = "staff";
    public const string Admin = "admin";
}

public sealed class CurrentUser(IHttpContextAccessor accessor) : ICurrentUser
{
    private ClaimsPrincipal Principal =>
        accessor.HttpContext?.User ?? throw new InvalidOperationException("There is no current request.");

    public string Id =>
        Principal.FindFirstValue(ClaimTypes.NameIdentifier) ?? throw new InvalidOperationException("The token has no subject.");

    public bool IsAdmin => Principal.IsInRole(Roles.Admin);
}
