-- finds one tenant by its public id (the guid we show to clients) and says which pool it lives in.
-- returns no row when the id does not exist. the API turns "no row" into a 404.

CREATE OR ALTER PROCEDURE iam.Tenant_GetByPublicId
    @PublicId uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    SELECT t.TenantId,
           t.PublicId,
           t.Slug,
           t.Name,
           t.PoolId,
           p.ConnectionAlias
    FROM iam.Tenants AS t
    JOIN iam.TenantPools AS p ON p.PoolId = t.PoolId
    WHERE t.PublicId = @PublicId;
END
GO
