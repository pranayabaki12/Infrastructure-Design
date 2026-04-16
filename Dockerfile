# ==============================================================================
# DOCKERFILE - OPTIMIZED FOR CLOUD RUN
# Multi-stage build with JRE 21 and layered JAR
# ==============================================================================

# ------------------------------------------------------------------------------
# Stage 1: Build
# ------------------------------------------------------------------------------
FROM maven:3.9-eclipse-temurin-21 AS builder

WORKDIR /app

# Copy POM first for dependency caching
COPY pom.xml .
RUN mvn dependency:go-offline -B

# Copy source and build
COPY src ./src
RUN mvn package -DskipTests -B

# Extract layered JAR for faster startup
RUN java -Djarmode=layertools -jar target/*.jar extract --destination extracted

# ------------------------------------------------------------------------------
# Stage 2: Runtime
# ------------------------------------------------------------------------------
FROM eclipse-temurin:21-jre-jammy AS runtime

# Security: Run as non-root user
RUN groupadd --system --gid 1001 appgroup && \
    useradd --system --uid 1001 --gid appgroup appuser

WORKDIR /app

# Copy layers in order of change frequency (least to most)
COPY --from=builder /app/extracted/dependencies/ ./
COPY --from=builder /app/extracted/spring-boot-loader/ ./
COPY --from=builder /app/extracted/snapshot-dependencies/ ./
COPY --from=builder /app/extracted/application/ ./

# Set ownership
RUN chown -R appuser:appgroup /app

# Switch to non-root user
USER appuser

# Cloud Run listens on PORT environment variable (default 8080)
ENV PORT=8080
EXPOSE 8080

# JVM Optimization for Cloud Run
# - UseContainerSupport: Respect container memory limits
# - MaxRAMPercentage: Use 75% of container memory for heap
# - UseG1GC: Good balance of throughput and latency
# - ExitOnOutOfMemoryError: Fail fast on OOM
ENV JAVA_TOOL_OPTIONS="\
    -XX:+UseContainerSupport \
    -XX:MaxRAMPercentage=75.0 \
    -XX:+UseG1GC \
    -XX:+ExitOnOutOfMemoryError \
    -Djava.security.egd=file:/dev/./urandom \
    -Dspring.backgroundpreinitializer.ignore=true"

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD curl -f http://localhost:8080/actuator/health/liveness || exit 1

# Run with layered JAR launcher for faster startup
ENTRYPOINT ["java", "org.springframework.boot.loader.launch.JarLauncher"]
