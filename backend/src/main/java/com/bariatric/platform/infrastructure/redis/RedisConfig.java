package com.bariatric.platform.infrastructure.redis;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.data.redis.connection.RedisConnectionFactory;
import org.springframework.data.redis.connection.RedisStandaloneConfiguration;
import org.springframework.data.redis.connection.lettuce.LettuceClientConfiguration;
import org.springframework.data.redis.connection.lettuce.LettuceConnectionFactory;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.data.redis.serializer.StringRedisSerializer;

import java.time.Duration;

/**
 * Redis configuration for session management, rate limiting, and caching.
 *
 * <p>Redis usage in this platform:
 * <ul>
 *   <li>Refresh tokens: {@code refresh:{userId}:{jti}} TTL 7 days</li>
 *   <li>Rate limiting: {@code ratelimit:{ipHash}:{category}} TTL 60s</li>
 *   <li>Tenant config cache: {@code tenant:{tenantId}:config} TTL 5 min</li>
 *   <li>Surgery capacity cache: {@code capacity:{tenantId}:{date}} TTL 30 min</li>
 * </ul>
 *
 * // SECURITY: PHI must NEVER be stored in Redis — only tokens, IDs, and counters
 * // SECURITY: All Redis keys must have explicit TTL — no perpetual keys allowed
 */
@Configuration
public class RedisConfig {

    @Value("${spring.data.redis.host:localhost}")
    private String redisHost;

    @Value("${spring.data.redis.port:6379}")
    private int redisPort;

    @Value("${spring.data.redis.password:}")
    private String redisPassword;

    @Value("${spring.data.redis.ssl.enabled:false}")
    private boolean sslEnabled;

    /**
     * Configures the Lettuce connection factory with optional TLS support.
     * In production, Redis connections MUST use TLS.
     *
     * @return the Lettuce connection factory
     */
    @Bean
    public RedisConnectionFactory redisConnectionFactory() {
        RedisStandaloneConfiguration serverConfig = new RedisStandaloneConfiguration();
        serverConfig.setHostName(redisHost);
        serverConfig.setPort(redisPort);
        if (!redisPassword.isBlank()) {
            serverConfig.setPassword(redisPassword);
        }

        LettuceClientConfiguration.LettuceClientConfigurationBuilder builder =
                LettuceClientConfiguration.builder()
                        .commandTimeout(Duration.ofSeconds(2))
                        .shutdownTimeout(Duration.ZERO);

        // SECURITY: Enable TLS for Redis in production
        if (sslEnabled) {
            builder.useSsl();
        }

        return new LettuceConnectionFactory(serverConfig, builder.build());
    }

    /**
     * Configures RedisTemplate with String serializers for all key-value operations.
     *
     * <p>String serialization is used throughout (not JdkSerializationRedisSerializer)
     * to ensure Redis data is human-readable for operations teams and avoids
     * Java deserialization vulnerabilities.
     *
     * // SECURITY: String serializer avoids Java deserialization vulnerabilities
     *
     * @param connectionFactory the Redis connection factory
     * @return configured RedisTemplate
     */
    @Bean
    public RedisTemplate<String, String> redisTemplate(RedisConnectionFactory connectionFactory) {
        RedisTemplate<String, String> template = new RedisTemplate<>();
        template.setConnectionFactory(connectionFactory);

        StringRedisSerializer stringSerializer = new StringRedisSerializer();
        template.setKeySerializer(stringSerializer);
        template.setValueSerializer(stringSerializer);
        template.setHashKeySerializer(stringSerializer);
        template.setHashValueSerializer(stringSerializer);
        template.afterPropertiesSet();

        return template;
    }
}
