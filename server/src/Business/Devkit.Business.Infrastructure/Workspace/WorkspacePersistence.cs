using System.Linq.Expressions;
using Devkit.Business.Domain.Abstractions;
using Devkit.DomainCommons.Entities;
using Devkit.Business.Domain.Workspace;
using Devkit.Business.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Devkit.Business.Infrastructure.Workspace;

public sealed class WorkspaceStore(BusinessDbContext db) : IWorkspaceStore
{
    public Task<Devkit.DomainCommons.Querying.PageResult<T>> PageAsync<T>(Devkit.DomainCommons.Querying.PageQuery query, Expression<Func<T, bool>> scope, CancellationToken ct = default) where T : class => db.PageAsync(query, scope, ct);
    public Task<T?> FindAsync<T>(Guid id, CancellationToken ct = default) where T : AuditableEntity => db.Set<T>().SingleOrDefaultAsync(x => x.Id == id, ct);
    public Task<List<T>> ListAsync<T>(Expression<Func<T, bool>>? predicate = null, CancellationToken ct = default) where T : AuditableEntity => (predicate is null ? db.Set<T>() : db.Set<T>().Where(predicate)).ToListAsync(ct);
    public void Add<T>(T entity) where T : AuditableEntity => db.Add(entity);
    public async Task SaveAsync(CancellationToken ct = default) => await db.SaveChangesAsync(ct);
    public Task RefreshAsync<T>(T entity, CancellationToken ct = default) where T : AuditableEntity => db.Entry(entity).ReloadAsync(ct);
    public async Task<T> TransactionAsync<T>(Func<Task<T>> action, CancellationToken ct = default) => await db.Database.CreateExecutionStrategy().ExecuteAsync(async () =>
    {
        await using var transaction = await db.Database.BeginTransactionAsync(System.Data.IsolationLevel.Serializable, ct);
        var result = await action();
        await db.SaveChangesAsync(ct);
        await transaction.CommitAsync(ct);
        return result;
    });
}

internal static class WorkspaceMapping
{
    public static void Base<T>(EntityTypeBuilder<T> b, string table) where T : AuditableEntity
    {
        b.HasBaseType((Type?)null);
        b.ToTable(table);
        b.HasKey(x => x.Id);
        b.HasQueryFilter(x => !x.IsDeleted);
        if (typeof(OwnedEntity).IsAssignableFrom(typeof(T)))
        {
            b.Property<int>("Revision").IsConcurrencyToken();
            b.HasIndex("OwnerId");
        }
    }
}

internal sealed class KnowledgeBaseMapping : IEntityTypeConfiguration<KnowledgeBase> { public void Configure(EntityTypeBuilder<KnowledgeBase> b) { WorkspaceMapping.Base(b, "study_knowledge_base"); b.Property(x=>x.Name).HasMaxLength(200); } }
internal sealed class SourceMapping : IEntityTypeConfiguration<KnowledgeSource> { public void Configure(EntityTypeBuilder<KnowledgeSource> b) { WorkspaceMapping.Base(b, "study_source"); b.Property(x=>x.Title).HasMaxLength(300); b.HasIndex(x=>x.KnowledgeBaseId); b.HasOne<KnowledgeBase>().WithMany().HasForeignKey(x=>x.KnowledgeBaseId).OnDelete(DeleteBehavior.Restrict); } }
internal sealed class VersionMapping : IEntityTypeConfiguration<SourceVersion> { public void Configure(EntityTypeBuilder<SourceVersion> b) { WorkspaceMapping.Base(b, "study_source_version"); b.HasIndex(x=>new {x.SourceId,x.Revision}).IsUnique(); b.HasOne<KnowledgeSource>().WithMany().HasForeignKey(x=>x.SourceId).OnDelete(DeleteBehavior.Restrict); } }
internal sealed class ChunkMapping : IEntityTypeConfiguration<KnowledgeChunk> { public void Configure(EntityTypeBuilder<KnowledgeChunk> b) { WorkspaceMapping.Base(b, "study_chunk"); b.HasIndex(x=>new{x.KnowledgeBaseId,x.SourceId,x.Revision}); b.HasOne<SourceVersion>().WithMany().HasForeignKey(x=>x.VersionId).OnDelete(DeleteBehavior.Restrict); } }
internal sealed class ProjectMapping : IEntityTypeConfiguration<StudyProject> { public void Configure(EntityTypeBuilder<StudyProject> b) { WorkspaceMapping.Base(b, "study_project"); b.Property(x=>x.Name).HasMaxLength(200); } }
internal sealed class QuestionMapping : IEntityTypeConfiguration<Question> { public void Configure(EntityTypeBuilder<Question> b) { WorkspaceMapping.Base(b, "study_question"); b.HasIndex(x=>new{x.KnowledgeBaseId,x.Status}); b.Property(x=>x.Status).HasMaxLength(30); b.HasOne<KnowledgeBase>().WithMany().HasForeignKey(x=>x.KnowledgeBaseId).OnDelete(DeleteBehavior.Restrict); } }
internal sealed class AttemptMapping : IEntityTypeConfiguration<StudyAttempt> { public void Configure(EntityTypeBuilder<StudyAttempt> b) { WorkspaceMapping.Base(b, "study_attempt"); b.HasIndex(x=>new{x.Status,x.DeadlineUtc}); b.Property(x=>x.Status).HasMaxLength(30); b.Property(x=>x.Score).HasPrecision(6,2); b.HasOne<StudyProject>().WithMany().HasForeignKey(x=>x.ProjectId).OnDelete(DeleteBehavior.Restrict); } }
internal sealed class MistakeMapping : IEntityTypeConfiguration<Mistake> { public void Configure(EntityTypeBuilder<Mistake> b) { WorkspaceMapping.Base(b, "study_mistake"); b.HasIndex(x=>new{x.OwnerId,x.ProjectId,x.QuestionId}).IsUnique(); } }
internal sealed class HistoryMapping : IEntityTypeConfiguration<QueryHistory> { public void Configure(EntityTypeBuilder<QueryHistory> b) { WorkspaceMapping.Base(b, "study_query_history"); b.HasIndex(x=>x.ProjectId); } }
internal sealed class JobMapping : IEntityTypeConfiguration<WorkJob> { public void Configure(EntityTypeBuilder<WorkJob> b) { WorkspaceMapping.Base(b, "workspace_job"); b.Property(x=>x.Status).HasMaxLength(30); b.HasIndex(x=>new{x.Status,x.LeaseUntilUtc}); } }

internal sealed class FileReleaseMapping : IEntityTypeConfiguration<FileRelease> { public void Configure(EntityTypeBuilder<FileRelease> b) { WorkspaceMapping.Base(b, "workspace_file_release_outbox"); b.HasIndex(x=>x.NotBeforeUtc); b.HasIndex(x=>new{x.EntityId,x.KeepIfVersionExists}).HasDatabaseName("ix_workspace_file_release_outbox_entity_version"); } }
