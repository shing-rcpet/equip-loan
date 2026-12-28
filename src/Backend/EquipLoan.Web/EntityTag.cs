using Microsoft.Net.Http.Headers;

namespace EquipLoan.Web;

/// <summary>Converts between a row version and the ETag / If-Match headers.</summary>
public static class EntityTag
{
    public static void Write(HttpResponse response, uint version) => response.Headers.ETag = $"\"{version}\"";

    /// <returns>False when If-Match is missing. An unreadable value yields a version that never matches.</returns>
    public static bool TryRead(HttpRequest request, out uint version)
    {
        version = 0;
        var tags = request.GetTypedHeaders().IfMatch;
        if (tags is not [EntityTagHeaderValue tag])
        {
            return request.Headers.IfMatch.Count > 0;
        }

        _ = uint.TryParse(tag.Tag.AsSpan().Trim('"'), out version);
        return true;
    }

    public static IResult Missing() => TypedResults.Problem(
        statusCode: StatusCodes.Status428PreconditionRequired, detail: "Send the ETag of the last read in If-Match.");
}
