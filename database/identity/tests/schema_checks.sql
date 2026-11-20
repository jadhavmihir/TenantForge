-- checks for the identity schema and procedures. run after the migrations (0001-0008), the triggers and the procedures folders.
-- each test runs in its own transaction and rolls back, so nothing is left behind (audit rows included).
-- read the Messages tab in SSMS, every line should start with PASS.
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

-- T01 expect error: tenant slug must be lowercase
BEGIN TRY
    BEGIN TRAN;
    INSERT iam.TenantPools (Name, Tier, ConnectionAlias, MaxTenants) VALUES (N'chk-pool', 'Pooled', 'ChkPool', 10);
    DECLARE @pool int = SCOPE_IDENTITY();
    INSERT iam.Tenants (Slug, Name, PoolId) VALUES ('Acme', N'Acme', @pool);
    ROLLBACK;
    PRINT 'FAIL T01: an uppercase slug was accepted';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT CASE WHEN ERROR_MESSAGE() LIKE '%CK_Tenants_Slug%' THEN 'PASS T01: slug must be lowercase'
               ELSE 'FAIL T01: wrong error: ' + ERROR_MESSAGE() END;
END CATCH
GO

-- T02 expect error: a pool cannot hold more tenants than its maximum
BEGIN TRY
    BEGIN TRAN;
    INSERT iam.TenantPools (Name, Tier, ConnectionAlias, MaxTenants, CurrentTenants)
    VALUES (N'chk-pool', 'Pooled', 'ChkPool', 1, 5);
    ROLLBACK;
    PRINT 'FAIL T02: an over-full pool was accepted';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT CASE WHEN ERROR_MESSAGE() LIKE '%CK_TenantPools_Current%' THEN 'PASS T02: pool capacity is enforced'
               ELSE 'FAIL T02: wrong error: ' + ERROR_MESSAGE() END;
END CATCH
GO

-- T03 expect error: same email twice in one tenant (case and spaces ignored)
BEGIN TRY
    BEGIN TRAN;
    INSERT iam.TenantPools (Name, Tier, ConnectionAlias, MaxTenants) VALUES (N'chk-pool', 'Pooled', 'ChkPool', 10);
    DECLARE @pool int = SCOPE_IDENTITY();
    INSERT iam.Tenants (Slug, Name, PoolId) VALUES ('acme', N'Acme', @pool);
    DECLARE @t int = SCOPE_IDENTITY();
    INSERT iam.Users (TenantId, Email, DisplayName) VALUES (@t, N'chk-t03@example.test', N'First');
    INSERT iam.Users (TenantId, Email, DisplayName) VALUES (@t, N'  CHK-T03@Example.Test ', N'Second');
    ROLLBACK;
    PRINT 'FAIL T03: a duplicate email was accepted';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT CASE WHEN ERROR_MESSAGE() LIKE '%UX_Users_Tenant_Email%' THEN 'PASS T03: email is unique per tenant'
               ELSE 'FAIL T03: wrong error: ' + ERROR_MESSAGE() END;
END CATCH
GO

-- T04 same email is allowed in another tenant, and again after a soft delete
BEGIN TRY
    BEGIN TRAN;
    INSERT iam.TenantPools (Name, Tier, ConnectionAlias, MaxTenants) VALUES (N'chk-pool', 'Pooled', 'ChkPool', 10);
    DECLARE @pool int = SCOPE_IDENTITY();
    INSERT iam.Tenants (Slug, Name, PoolId) VALUES ('acme', N'Acme', @pool);
    DECLARE @t1 int = SCOPE_IDENTITY();
    INSERT iam.Tenants (Slug, Name, PoolId) VALUES ('globex', N'Globex', @pool);
    DECLARE @t2 int = SCOPE_IDENTITY();
    INSERT iam.Users (TenantId, Email, DisplayName) VALUES (@t1, N'chk-t04@example.test', N'A');
    DECLARE @u bigint = SCOPE_IDENTITY();
    INSERT iam.Users (TenantId, Email, DisplayName) VALUES (@t2, N'chk-t04@example.test', N'A');
    DELETE FROM iam.Users WHERE UserId = @u;
    INSERT iam.Users (TenantId, Email, DisplayName) VALUES (@t1, N'chk-t04@example.test', N'A');
    DECLARE @n int = (SELECT COUNT(*) FROM iam.Users WHERE EmailNormalized = N'chk-t04@example.test');
    DECLARE @soft int = (SELECT COUNT(*) FROM iam.Users WHERE UserId = @u AND IsDeleted = 1);
    ROLLBACK;
    PRINT CASE WHEN @n = 3 AND @soft = 1 THEN 'PASS T04: email reuse across tenants and after soft delete works'
               ELSE 'FAIL T04: expected 3 rows and 1 soft-deleted, got ' + CONVERT(varchar(10), @n) + ' and ' + CONVERT(varchar(10), @soft) END;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'FAIL T04: ' + ERROR_MESSAGE();
END CATCH
GO

-- T05 expect error: only one active signing key
BEGIN TRY
    BEGIN TRAN;
    INSERT iam.SigningKeys (Kid, PublicKey, PrivateKeyProtected, Status) VALUES ('chk-k1', N'pub', 0x01, 'Active');
    INSERT iam.SigningKeys (Kid, PublicKey, PrivateKeyProtected, Status) VALUES ('chk-k2', N'pub', 0x01, 'Active');
    ROLLBACK;
    PRINT 'FAIL T05: two active signing keys were accepted';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT CASE WHEN ERROR_MESSAGE() LIKE '%UX_SigningKeys_OneActive%' THEN 'PASS T05: only one active signing key'
               ELSE 'FAIL T05: wrong error: ' + ERROR_MESSAGE() END;
END CATCH
GO

-- T06 expect error: duplicate system role name (needs 0007)
BEGIN TRY
    BEGIN TRAN;
    INSERT iam.Roles (TenantId, Name, IsSystem) VALUES (NULL, N'TenantAdmin', 1);
    ROLLBACK;
    PRINT 'FAIL T06: a duplicate system role was accepted';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT CASE WHEN ERROR_MESSAGE() LIKE '%UX_Roles_Tenant_Name%' THEN 'PASS T06: system role names are unique'
               ELSE 'FAIL T06: wrong error: ' + ERROR_MESSAGE() END;
END CATCH
GO

-- T07 expect error: the audit log cannot be updated
BEGIN TRY
    BEGIN TRAN;
    INSERT iam.TenantPools (Name, Tier, ConnectionAlias, MaxTenants) VALUES (N'chk-pool', 'Pooled', 'ChkPool', 10);
    DECLARE @pool int = SCOPE_IDENTITY();
    INSERT iam.Tenants (Slug, Name, PoolId) VALUES ('acme', N'Acme', @pool);
    UPDATE audit.AuditLog SET Action = 'TAMPERED' WHERE AuditId = (SELECT MAX(AuditId) FROM audit.AuditLog);
    ROLLBACK;
    PRINT 'FAIL T07: an audit row was updated';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT CASE WHEN ERROR_MESSAGE() LIKE '%append-only%' THEN 'PASS T07: audit log cannot be updated'
               ELSE 'FAIL T07: wrong error: ' + ERROR_MESSAGE() END;
END CATCH
GO

-- T08 expect error: the audit log cannot be deleted from
BEGIN TRY
    BEGIN TRAN;
    INSERT iam.TenantPools (Name, Tier, ConnectionAlias, MaxTenants) VALUES (N'chk-pool', 'Pooled', 'ChkPool', 10);
    DECLARE @pool int = SCOPE_IDENTITY();
    INSERT iam.Tenants (Slug, Name, PoolId) VALUES ('acme', N'Acme', @pool);
    DELETE FROM audit.AuditLog WHERE AuditId = (SELECT MAX(AuditId) FROM audit.AuditLog);
    ROLLBACK;
    PRINT 'FAIL T08: an audit row was deleted';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT CASE WHEN ERROR_MESSAGE() LIKE '%append-only%' THEN 'PASS T08: audit log cannot be deleted from'
               ELSE 'FAIL T08: wrong error: ' + ERROR_MESSAGE() END;
END CATCH
GO

-- T09 a DELETE on a user becomes a soft delete, and both changes are audited
BEGIN TRY
    BEGIN TRAN;
    INSERT iam.TenantPools (Name, Tier, ConnectionAlias, MaxTenants) VALUES (N'chk-pool', 'Pooled', 'ChkPool', 10);
    DECLARE @pool int = SCOPE_IDENTITY();
    INSERT iam.Tenants (Slug, Name, PoolId) VALUES ('acme', N'Acme', @pool);
    DECLARE @t int = SCOPE_IDENTITY();
    INSERT iam.Users (TenantId, Email, DisplayName) VALUES (@t, N'chk-t09@example.test', N'Nine');
    DECLARE @u bigint = SCOPE_IDENTITY();
    DELETE FROM iam.Users WHERE UserId = @u;
    DECLARE @stillThere int = (SELECT COUNT(*) FROM iam.Users WHERE UserId = @u AND IsDeleted = 1);
    DECLARE @ins int = (SELECT COUNT(*) FROM audit.AuditLog WHERE EntityType = 'iam.Users' AND EntityId = CONVERT(varchar(100), @u) AND Action = 'INSERT');
    DECLARE @soft int = (SELECT COUNT(*) FROM audit.AuditLog WHERE EntityType = 'iam.Users' AND EntityId = CONVERT(varchar(100), @u) AND Action = 'SOFT_DELETE');
    ROLLBACK;
    PRINT CASE WHEN @stillThere = 1 AND @ins = 1 AND @soft = 1 THEN 'PASS T09: soft delete works and is audited'
               ELSE 'FAIL T09: soft-deleted rows=' + CONVERT(varchar(10), @stillThere) + ', INSERT audits=' + CONVERT(varchar(10), @ins) + ', SOFT_DELETE audits=' + CONVERT(varchar(10), @soft) END;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'FAIL T09: ' + ERROR_MESSAGE();
END CATCH
GO

-- T10 the audit row records the acting user from SESSION_CONTEXT
BEGIN TRY
    BEGIN TRAN;
    INSERT iam.TenantPools (Name, Tier, ConnectionAlias, MaxTenants) VALUES (N'chk-pool', 'Pooled', 'ChkPool', 10);
    DECLARE @pool int = SCOPE_IDENTITY();
    INSERT iam.Tenants (Slug, Name, PoolId) VALUES ('acme', N'Acme', @pool);
    DECLARE @t int = SCOPE_IDENTITY();
    INSERT iam.Users (TenantId, Email, DisplayName) VALUES (@t, N'chk-t10@example.test', N'Ten');
    DECLARE @u bigint = SCOPE_IDENTITY();
    EXEC sp_set_session_context N'actor_user_id', 42;
    UPDATE iam.Users SET DisplayName = N'Ten (edited)', Version = Version + 1 WHERE UserId = @u;
    DECLARE @hit int = (SELECT COUNT(*) FROM audit.AuditLog WHERE EntityType = 'iam.Users' AND EntityId = CONVERT(varchar(100), @u) AND Action = 'UPDATE' AND ActorUserId = 42);
    EXEC sp_set_session_context N'actor_user_id', NULL;
    ROLLBACK;
    PRINT CASE WHEN @hit = 1 THEN 'PASS T10: audit captures the acting user'
               ELSE 'FAIL T10: expected 1 audit row with actor 42, got ' + CONVERT(varchar(10), @hit) END;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    EXEC sp_set_session_context N'actor_user_id', NULL;
    PRINT 'FAIL T10: ' + ERROR_MESSAGE();
END CATCH
GO

-- T11 credentials are never audited: there must be no trigger on iam.UserCredentials
IF NOT EXISTS (SELECT 1 FROM sys.triggers WHERE parent_id = OBJECT_ID(N'iam.UserCredentials'))
    PRINT 'PASS T11: no audit trigger on iam.UserCredentials, so hashes never reach the audit log';
ELSE
    PRINT 'FAIL T11: a trigger exists on iam.UserCredentials';
GO

-- T12 reference data is present (needs 0007)
DECLARE @perms int = (SELECT COUNT(*) FROM iam.Permissions);
DECLARE @roles int = (SELECT COUNT(*) FROM iam.Roles WHERE IsSystem = 1 AND TenantId IS NULL);
DECLARE @adminPerms int = (SELECT COUNT(*) FROM iam.RolePermissions rp JOIN iam.Roles r ON r.RoleId = rp.RoleId WHERE r.Name = N'TenantAdmin' AND r.TenantId IS NULL);
PRINT CASE WHEN @perms = 12 AND @roles = 4 AND @adminPerms = 10 THEN 'PASS T12: 12 permissions, 4 system roles, TenantAdmin has 10 permissions'
           ELSE 'FAIL T12: permissions=' + CONVERT(varchar(10), @perms) + ', system roles=' + CONVERT(varchar(10), @roles) + ', TenantAdmin permissions=' + CONVERT(varchar(10), @adminPerms) END;
GO

-- procedure tests. a procedure that fails ends the whole test transaction (XACT_ABORT), so tests that
-- expect an error only check the message, and tests that check data use calls that succeed.

-- T13 Tenant_Create puts the tenant in a pool with room and raises the pool counter
BEGIN TRY
    BEGIN TRAN;
    INSERT iam.TenantPools (Name, Tier, ConnectionAlias, MaxTenants) VALUES (N'chk-pool', 'Pooled', 'ChkPool', 2);
    DECLARE @pool int = SCOPE_IDENTITY();
    UPDATE iam.TenantPools SET Status = 'Disabled' WHERE PoolId <> @pool;   -- so only our test pool can be picked
    DECLARE @r TABLE (TenantId int, PublicId uniqueidentifier, Slug varchar(63), Name nvarchar(200), PoolId int, ConnectionAlias varchar(100));
    INSERT @r EXEC iam.Tenant_Create @Slug = 'chk-t13', @Name = N'Thirteen';
    DECLARE @inPool int = (SELECT COUNT(*) FROM @r WHERE PoolId = @pool);
    DECLARE @count int = (SELECT CurrentTenants FROM iam.TenantPools WHERE PoolId = @pool);
    ROLLBACK;
    PRINT CASE WHEN @inPool = 1 AND @count = 1 THEN 'PASS T13: Tenant_Create takes a seat and returns the tenant'
               ELSE 'FAIL T13: rows in pool=' + CONVERT(varchar(10), @inPool) + ', CurrentTenants=' + CONVERT(varchar(10), @count) END;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'FAIL T13: ' + ERROR_MESSAGE();
END CATCH
GO

-- T14 expect error: Tenant_Create refuses when no pool has room
BEGIN TRY
    BEGIN TRAN;
    INSERT iam.TenantPools (Name, Tier, ConnectionAlias, MaxTenants) VALUES (N'chk-pool', 'Pooled', 'ChkPool', 1);
    DECLARE @pool int = SCOPE_IDENTITY();
    UPDATE iam.TenantPools SET Status = 'Disabled' WHERE PoolId <> @pool;
    DECLARE @r TABLE (TenantId int, PublicId uniqueidentifier, Slug varchar(63), Name nvarchar(200), PoolId int, ConnectionAlias varchar(100));
    INSERT @r EXEC iam.Tenant_Create @Slug = 'chk-t14a', @Name = N'First';    -- takes the only seat
    EXEC iam.Tenant_Create @Slug = 'chk-t14b', @Name = N'Second';             -- must fail
    ROLLBACK;
    PRINT 'FAIL T14: a tenant was created in a full pool';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT CASE WHEN ERROR_MESSAGE() LIKE '%No pool has room%' THEN 'PASS T14: a full pool refuses new tenants'
               ELSE 'FAIL T14: wrong error: ' + ERROR_MESSAGE() END;
END CATCH
GO

-- T15 User_Create makes the user and the credentials row together
BEGIN TRY
    BEGIN TRAN;
    INSERT iam.TenantPools (Name, Tier, ConnectionAlias, MaxTenants) VALUES (N'chk-pool', 'Pooled', 'ChkPool', 10);
    DECLARE @pool int = SCOPE_IDENTITY();
    INSERT iam.Tenants (Slug, Name, PoolId) VALUES ('acme', N'Acme', @pool);
    DECLARE @t int = SCOPE_IDENTITY();
    DECLARE @r TABLE (UserId bigint, PublicId uniqueidentifier, TenantId int, Email nvarchar(320), DisplayName nvarchar(200), Status varchar(20));
    INSERT @r EXEC iam.User_Create @TenantId = @t, @Email = N'chk-t15@example.test', @DisplayName = N'Fifteen',
                                   @PasswordHash = 'pbkdf2-sha256$600000$salt$hash';
    DECLARE @u bigint = (SELECT UserId FROM @r);
    DECLARE @users int = (SELECT COUNT(*) FROM iam.Users WHERE UserId = @u);
    DECLARE @creds int = (SELECT COUNT(*) FROM iam.UserCredentials WHERE UserId = @u);
    ROLLBACK;
    PRINT CASE WHEN @users = 1 AND @creds = 1 THEN 'PASS T15: User_Create writes the user and the credentials together'
               ELSE 'FAIL T15: users=' + CONVERT(varchar(10), @users) + ', credentials=' + CONVERT(varchar(10), @creds) END;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'FAIL T15: ' + ERROR_MESSAGE();
END CATCH
GO

-- T16 expect error: User_Create for a tenant that does not exist
BEGIN TRY
    EXEC iam.User_Create @TenantId = -1, @Email = N'chk-t16@example.test', @DisplayName = N'Sixteen',
                         @PasswordHash = 'pbkdf2-sha256$600000$salt$hash';
    PRINT 'FAIL T16: a user was created in a tenant that does not exist';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT CASE WHEN ERROR_MESSAGE() LIKE '%Tenant not found%' THEN 'PASS T16: unknown tenant is refused'
               ELSE 'FAIL T16: wrong error: ' + ERROR_MESSAGE() END;
END CATCH
GO

-- T17 User_GetForLogin ignores case and spaces in the email, and only looks inside the given tenant
BEGIN TRY
    BEGIN TRAN;
    INSERT iam.TenantPools (Name, Tier, ConnectionAlias, MaxTenants) VALUES (N'chk-pool', 'Pooled', 'ChkPool', 10);
    DECLARE @pool int = SCOPE_IDENTITY();
    INSERT iam.Tenants (Slug, Name, PoolId) VALUES ('acme', N'Acme', @pool);
    DECLARE @t1 int = SCOPE_IDENTITY();
    INSERT iam.Tenants (Slug, Name, PoolId) VALUES ('globex', N'Globex', @pool);
    DECLARE @t2 int = SCOPE_IDENTITY();
    INSERT iam.Users (TenantId, Email, DisplayName) VALUES (@t1, N'chk-t17@example.test', N'Seventeen');
    DECLARE @u bigint = SCOPE_IDENTITY();
    INSERT iam.UserCredentials (UserId, PasswordHash) VALUES (@u, 'pbkdf2-sha256$600000$salt$hash');
    DECLARE @r TABLE (UserId bigint, PublicId uniqueidentifier, TenantId int, Email nvarchar(320), DisplayName nvarchar(200),
                      Status varchar(20), PermVersion int, PasswordHash varchar(200), FailedAttemptCount int, LockedUntil datetime2(3));
    INSERT @r EXEC iam.User_GetForLogin @TenantId = @t1, @Email = N'  CHK-T17@Example.Test ';
    DECLARE @found int = (SELECT COUNT(*) FROM @r);
    DELETE FROM @r;
    INSERT @r EXEC iam.User_GetForLogin @TenantId = @t2, @Email = N'chk-t17@example.test';
    DECLARE @other int = (SELECT COUNT(*) FROM @r);
    ROLLBACK;
    PRINT CASE WHEN @found = 1 AND @other = 0 THEN 'PASS T17: login lookup ignores case and spaces and stays inside the tenant'
               ELSE 'FAIL T17: found=' + CONVERT(varchar(10), @found) + ', in other tenant=' + CONVERT(varchar(10), @other) END;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'FAIL T17: ' + ERROR_MESSAGE();
END CATCH
GO

-- T18 five failed logins lock the account, a success cannot clear a running lock, an expired lock clears
BEGIN TRY
    BEGIN TRAN;
    INSERT iam.TenantPools (Name, Tier, ConnectionAlias, MaxTenants) VALUES (N'chk-pool', 'Pooled', 'ChkPool', 10);
    DECLARE @pool int = SCOPE_IDENTITY();
    INSERT iam.Tenants (Slug, Name, PoolId) VALUES ('acme', N'Acme', @pool);
    DECLARE @t int = SCOPE_IDENTITY();
    INSERT iam.Users (TenantId, Email, DisplayName) VALUES (@t, N'chk-t18@example.test', N'Eighteen');
    DECLARE @u bigint = SCOPE_IDENTITY();
    INSERT iam.UserCredentials (UserId, PasswordHash) VALUES (@u, 'pbkdf2-sha256$600000$salt$hash');
    DECLARE @r TABLE (FailedAttemptCount int, LockedUntil datetime2(3));
    DECLARE @i int = 1;
    WHILE @i <= 5
    BEGIN
        INSERT @r EXEC iam.Login_RecordAttempt @TenantId = @t, @Email = N'chk-t18@example.test', @UserId = @u,
                                               @Success = 0, @Reason = 'BadPassword', @Ip = '127.0.0.1';
        SET @i += 1;
    END
    DECLARE @afterFails int = (SELECT FailedAttemptCount FROM iam.UserCredentials WHERE UserId = @u);
    DECLARE @locked int = (SELECT COUNT(*) FROM iam.UserCredentials WHERE UserId = @u AND LockedUntil > SYSUTCDATETIME());

    INSERT @r EXEC iam.Login_RecordAttempt @TenantId = @t, @Email = N'chk-t18@example.test', @UserId = @u,
                                           @Success = 1, @Ip = '127.0.0.1';
    DECLARE @stillLocked int = (SELECT COUNT(*) FROM iam.UserCredentials WHERE UserId = @u AND LockedUntil > SYSUTCDATETIME() AND FailedAttemptCount = 5);

    UPDATE iam.UserCredentials SET LockedUntil = DATEADD(MINUTE, -1, SYSUTCDATETIME()) WHERE UserId = @u;   -- pretend the 15 minutes passed
    INSERT @r EXEC iam.Login_RecordAttempt @TenantId = @t, @Email = N'chk-t18@example.test', @UserId = @u,
                                           @Success = 1, @Ip = '127.0.0.1';
    DECLARE @cleared int = (SELECT COUNT(*) FROM iam.UserCredentials WHERE UserId = @u AND LockedUntil IS NULL AND FailedAttemptCount = 0);
    DECLARE @attempts int = (SELECT COUNT(*) FROM iam.LoginAttempts WHERE EmailNormalized = N'chk-t18@example.test');
    ROLLBACK;
    PRINT CASE WHEN @afterFails = 5 AND @locked = 1 AND @stillLocked = 1 AND @cleared = 1 AND @attempts = 7
               THEN 'PASS T18: lock after 5 failures, success cannot clear it, expired lock clears, all 7 tries logged'
               ELSE 'FAIL T18: count=' + CONVERT(varchar(10), @afterFails) + ', locked=' + CONVERT(varchar(10), @locked)
                  + ', still locked after success=' + CONVERT(varchar(10), @stillLocked) + ', cleared after expiry=' + CONVERT(varchar(10), @cleared)
                  + ', attempts logged=' + CONVERT(varchar(10), @attempts) END;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'FAIL T18: ' + ERROR_MESSAGE();
END CATCH
GO

-- T19 the app role can run a procedure but cannot read a table directly (a throwaway user stands in for the api)
BEGIN TRY
    BEGIN TRAN;
    CREATE USER chk_app_user WITHOUT LOGIN;
    ALTER ROLE tf_app_identity ADD MEMBER chk_app_user;
    DECLARE @denied int = 0;
    DECLARE @worked int = 0;
    DECLARE @r TABLE (UserId bigint, PublicId uniqueidentifier, TenantId int, Email nvarchar(320), DisplayName nvarchar(200),
                      Status varchar(20), PermVersion int, PasswordHash varchar(200), FailedAttemptCount int, LockedUntil datetime2(3));
    EXECUTE AS USER = 'chk_app_user';
    BEGIN TRY
        DECLARE @x int = (SELECT COUNT(*) FROM iam.UserCredentials);
    END TRY
    BEGIN CATCH
        SET @denied = 1;
    END CATCH
    BEGIN TRY
        INSERT @r EXEC iam.User_GetForLogin @TenantId = -1, @Email = N'nobody@example.test';
        SET @worked = 1;
    END TRY
    BEGIN CATCH
        SET @worked = 0;
    END CATCH
    REVERT;
    ROLLBACK;
    PRINT CASE WHEN @denied = 1 AND @worked = 1 THEN 'PASS T19: the app role can run procedures but cannot read tables directly'
               ELSE 'FAIL T19: direct read denied=' + CONVERT(varchar(10), @denied) + ', procedure ran=' + CONVERT(varchar(10), @worked) END;
END TRY
BEGIN CATCH
    BEGIN TRY REVERT; END TRY BEGIN CATCH END CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT 'FAIL T19: ' + ERROR_MESSAGE();
END CATCH
GO
