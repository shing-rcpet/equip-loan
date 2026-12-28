namespace EquipLoan.Application;

public interface ICurrentUser
{
    string Id { get; }
    bool IsAdmin { get; }
}

/// <summary>Adds an audit entry to the current unit of work, so it commits with the change itself.</summary>
public interface IAuditTrail
{
    void Record(string action, string entityType, Guid entityId);
}

public interface IUnitOfWork
{
    /// <exception cref="StaleVersionException">Someone else changed the data first.</exception>
    Task SaveChangesAsync(CancellationToken cancellationToken);
}

/// <summary>Mapped to 404.</summary>
public sealed class EntityNotFoundException() : Exception("The resource does not exist.");

/// <summary>Mapped to 412.</summary>
public sealed class StaleVersionException() : Exception("The resource was changed by someone else. Reload and try again.");
