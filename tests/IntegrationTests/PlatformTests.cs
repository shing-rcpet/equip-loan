using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using System.Text.RegularExpressions;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using EquipLoan.Infrastructure;

namespace IntegrationTests;

[Collection(ApiCollection.Name)]
public partial class PlatformTests(ApiFactory factory)
{
    [Fact]
    public async Task Health_returns_ok_without_login()
    {
        var response = await factory.CreateClient().GetAsync("/health");

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
    }

    [Fact]
    public void Every_model_change_has_a_migration()
    {
        using var scope = factory.Services.CreateScope();

        Assert.False(scope.ServiceProvider.GetRequiredService<AppDbContext>().Database.HasPendingModelChanges());
    }

    [Fact]
    public async Task Endpoints_match_the_contracts()
    {
        var document = await factory.CreateClient().GetFromJsonAsync<JsonElement>("/openapi/v1.json");
        var actual = document.GetProperty("paths").EnumerateObject()
            .SelectMany(path => path.Value.EnumerateObject().Select(o => $"{o.Name} {path.Name.TrimEnd('/')}"));

        Assert.Equal(ReadContracts().Order(), actual.Order());
    }

    /// <summary>Reads "method path" from the fixed two-space layout of contracts/*.yaml.</summary>
    private static IEnumerable<string> ReadContracts()
    {
        var root = new DirectoryInfo(AppContext.BaseDirectory);
        while (!Directory.Exists(Path.Combine(root!.FullName, "contracts")))
        {
            root = root.Parent;
        }

        foreach (var file in Directory.EnumerateFiles(Path.Combine(root.FullName, "contracts"), "*.yaml"))
        {
            var path = "";
            foreach (var line in File.ReadLines(file))
            {
                if (PathLine().Match(line) is { Success: true } p)
                {
                    path = p.Groups[1].Value;
                }
                else if (MethodLine().Match(line) is { Success: true } m)
                {
                    yield return $"{m.Groups[1].Value} {path}";
                }
            }
        }
    }

    [GeneratedRegex(@"^  (/\S*):\s*$")]
    private static partial Regex PathLine();

    [GeneratedRegex(@"^    (get|post|put|patch|delete):\s*$")]
    private static partial Regex MethodLine();
}
