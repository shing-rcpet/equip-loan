namespace UnitTests;

public class LayerDependencyTests
{
    private static readonly string[] ForbiddenPrefixes =
        ["Microsoft.EntityFrameworkCore", "Microsoft.AspNetCore", "Npgsql"];

    [Theory]
    [InlineData(typeof(EquipLoan.Core.AssemblyMarker))]
    [InlineData(typeof(EquipLoan.Application.AssemblyMarker))]
    public void Inner_layers_do_not_use_infrastructure_or_web_frameworks(Type marker)
    {
        var violations = marker.Assembly.GetReferencedAssemblies()
            .Select(assembly => assembly.Name!)
            .Where(name => ForbiddenPrefixes.Any(prefix => name.StartsWith(prefix, StringComparison.Ordinal)));

        Assert.Empty(violations);
    }
}
