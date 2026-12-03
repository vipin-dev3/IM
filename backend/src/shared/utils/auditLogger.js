const defaultPool = require('../db/pool');

/**
 * Records an operational activity entry without failing the caller's request
 * if logging encounters a transient error.
 */
async function logActivity(dbClientOrPool, {
    storeId,
    actorEmail = 'system',
    actorRole = 'owner',
    action,
    entityType,
    entityId = null,
    details = '',
}) {
    if (!storeId || !action) return;
    const executor = dbClientOrPool || defaultPool;
    try {
        await executor.query(
            `INSERT INTO activity_logs (store_id, actor_email, actor_role, action, entity_type, entity_id, details)
             VALUES ($1, $2, $3, $4, $5, $6, $7)`,
            [storeId, actorEmail, actorRole, action, entityType || null, entityId ? String(entityId) : null, details]
        );
    } catch (err) {
        console.warn('Activity audit log write skipped:', err.message);
    }
}

module.exports = {
    logActivity,
};
