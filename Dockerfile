# Build stage: uses Maven + Java 21 to produce the Spring Boot jar
FROM maven:3.9-eclipse-temurin-21 AS builder
WORKDIR /app
COPY pom.xml .
# Cache dependencies (speeds up rebuilds)
RUN mvn dependency:go-offline -B
COPY src ./src
RUN mvn clean package -DskipTests -B

# Run stage: official MySQL 8.4 image + Java 21 runtime + the backend jar.
# Both MySQL and the backend run in this single container (see entrypoint.sh).
FROM mysql:8.4
RUN microdnf install -y java-21-openjdk-headless && microdnf clean all

WORKDIR /app
COPY --from=builder /app/target/stock-intelligence-0.1.0.jar app.jar
COPY entrypoint.sh /app/entrypoint.sh
RUN sed -i 's/\r$//' /app/entrypoint.sh && chmod +x /app/entrypoint.sh

# MySQL listens on 3306 inside the container; the backend listens on $PORT (default 8080).
EXPOSE 8080
ENTRYPOINT ["/app/entrypoint.sh"]
