# =============================================================================
# Bariatric Platform Backend — Multi-Stage Docker Build
# Java 21 + Spring Boot 3.2.3 + ZGC Garbage Collector
# =============================================================================

# ===== STAGE 1: BUILD =====
FROM eclipse-temurin:21-jdk-jammy AS builder

WORKDIR /build

# Copy Maven wrapper and POM first (Docker layer caching for dependencies)
COPY mvnw .
COPY .mvn .mvn
COPY pom.xml .

# Download dependencies (cached if pom.xml unchanged)
RUN chmod +x mvnw && ./mvnw dependency:go-offline -q

# Copy source code
COPY src ./src

# Build the application (skip tests for Docker build — tests run in CI separately)
RUN ./mvnw package -DskipTests -q

# Extract the layered JAR for optimal Docker layer caching
RUN java -Djarmode=layertools -jar target/*.jar extract --destination /build/layers

# ===== STAGE 2: RUNTIME =====
FROM eclipse-temurin:21-jre-jammy AS runtime

# SECURITY: Run as non-root user (prevents privilege escalation)
# COMPLIANCE: HIPAA 45 CFR §164.312(a)(1) - Minimum necessary access
RUN groupadd -r bariatric && useradd -r -g bariatric -s /sbin/nologin bariatric

WORKDIR /app

# Copy layered JAR from builder stage (optimized layer order for caching)
COPY --from=builder --chown=bariatric:bariatric /build/layers/dependencies ./
COPY --from=builder --chown=bariatric:bariatric /build/layers/spring-boot-loader ./
COPY --from=builder --chown=bariatric:bariatric /build/layers/snapshot-dependencies ./
COPY --from=builder --chown=bariatric:bariatric /build/layers/application ./

# Switch to non-root user before any runtime operations
USER bariatric

# Expose application port (non-privileged port)
EXPOSE 8080

# Health check for container orchestration (Kubernetes/ECS)
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD curl -f http://localhost:8080/actuator/health || exit 1

# ===== JVM CONFIGURATION =====
# ZGC: Low-latency GC suitable for healthcare applications where pause times matter
# -Xmx768m: Memory limit (adjust based on deployment)
# -Djava.security.egd: Faster SecureRandom initialization
# --enable-preview: Java 21 preview features (sealed interfaces, records)
ENTRYPOINT ["java", \
    "-XX:+UseZGC", \
    "-XX:+ZGenerational", \
    "-Xmx768m", \
    "-Xms256m", \
    "-XX:MaxMetaspaceSize=256m", \
    "-Djava.security.egd=file:/dev/./urandom", \
    "-Dspring.profiles.active=${SPRING_PROFILES_ACTIVE:-prod}", \
    "--enable-preview", \
    "-Djava.awt.headless=true", \
    "-XX:+HeapDumpOnOutOfMemoryError", \
    "-XX:HeapDumpPath=/tmp/heap-dump.hprof", \
    "org.springframework.boot.loader.launch.JarLauncher"]
