namespace EquipLoan.Core;

/// <summary>A request is well-formed but conflicts with a business rule. Mapped to 409.</summary>
public sealed class BusinessRuleException(string message) : Exception(message);
