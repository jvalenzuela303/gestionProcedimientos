package com.bariatric.platform.infrastructure.persistence.adapter;

import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.ClinicalCenterConfigPort;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

import java.time.Duration;

/**
 * Adapter for clinical center configuration with Redis caching.
 *
 * <p>Configuration is cached in Redis for 5 minutes to reduce database load.
 * Redis key pattern: {@code tenant:{tenantId}:config:{property}}
 *
 * // SECURITY: No PHI stored in this cache — only operational configuration
 */
@Component
public class ClinicalCenterConfigAdapter implements ClinicalCenterConfigPort {

    private static final Logger log = LoggerFactory.getLogger(ClinicalCenterConfigAdapter.class);

    private static final String CACHE_KEY_PREFIX = "tenant:";
    private static final Duration CACHE_TTL = Duration.ofMinutes(5);
    private static final int DEFAULT_MAX_DAILY_SURGERIES = 5;
    private static final int DEFAULT_RETENTION_MONTHS = 84; // 7 years (HIPAA minimum)

    private final JdbcTemplate jdbcTemplate;
    private final RedisTemplate<String, String> redisTemplate;

    public ClinicalCenterConfigAdapter(JdbcTemplate jdbcTemplate,
                                        RedisTemplate<String, String> redisTemplate) {
        this.jdbcTemplate = jdbcTemplate;
        this.redisTemplate = redisTemplate;
    }

    @Override
    public int getMaxDailySurgeries(TenantId tenantId) {
        String cacheKey = CACHE_KEY_PREFIX + tenantId + ":config:max_daily_surgeries";
        String cached = redisTemplate.opsForValue().get(cacheKey);
        if (cached != null) {
            return Integer.parseInt(cached);
        }
        try {
            Integer result = jdbcTemplate.queryForObject(
                    "SELECT max_daily_surgeries FROM clinical_centers WHERE id = ?::uuid",
                    Integer.class,
                    tenantId.toString()
            );
            int value = result != null ? result : DEFAULT_MAX_DAILY_SURGERIES;
            // SECURITY: Always set TTL on Redis keys
            redisTemplate.opsForValue().set(cacheKey, String.valueOf(value), CACHE_TTL);
            return value;
        } catch (Exception e) {
            log.warn("Could not load max_daily_surgeries for tenant {}, using default: {}",
                    tenantId, DEFAULT_MAX_DAILY_SURGERIES);
            return DEFAULT_MAX_DAILY_SURGERIES;
        }
    }

    @Override
    public int getDataRetentionMonths(TenantId tenantId) {
        String cacheKey = CACHE_KEY_PREFIX + tenantId + ":config:retention_months";
        String cached = redisTemplate.opsForValue().get(cacheKey);
        if (cached != null) {
            return Integer.parseInt(cached);
        }
        try {
            Integer result = jdbcTemplate.queryForObject(
                    "SELECT data_retention_months FROM clinical_centers WHERE id = ?::uuid",
                    Integer.class,
                    tenantId.toString()
            );
            int value = result != null ? result : DEFAULT_RETENTION_MONTHS;
            redisTemplate.opsForValue().set(cacheKey, String.valueOf(value), CACHE_TTL);
            return value;
        } catch (Exception e) {
            log.warn("Could not load retention_months for tenant {}, using default: {}",
                    tenantId, DEFAULT_RETENTION_MONTHS);
            return DEFAULT_RETENTION_MONTHS;
        }
    }

    @Override
    public String getTimeZone(TenantId tenantId) {
        String cacheKey = CACHE_KEY_PREFIX + tenantId + ":config:timezone";
        String cached = redisTemplate.opsForValue().get(cacheKey);
        if (cached != null) {
            return cached;
        }
        try {
            String result = jdbcTemplate.queryForObject(
                    "SELECT time_zone FROM clinical_centers WHERE id = ?::uuid",
                    String.class,
                    tenantId.toString()
            );
            String tz = result != null ? result : "America/Mexico_City";
            redisTemplate.opsForValue().set(cacheKey, tz, CACHE_TTL);
            return tz;
        } catch (Exception e) {
            log.warn("Could not load time_zone for tenant {}, using default", tenantId);
            return "America/Mexico_City";
        }
    }
}
