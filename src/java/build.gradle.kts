plugins {
    kotlin("jvm") version "2.4.10"
}

group = "com.aitesting"
version = "0.1.0"

repositories {
    mavenCentral()
}

dependencies {
    // LangChain4j
    implementation("dev.langchain4j:langchain4j:1.19.0")
    implementation("dev.langchain4j:langchain4j-bedrock:1.19.0")

    // LangGraph4j
    implementation("org.bsc.langgraph4j:langgraph4j-core:1.0.0")

    // OpenTelemetry
    implementation("io.opentelemetry:opentelemetry-sdk:1.49.0")
    implementation("io.opentelemetry:opentelemetry-exporter-otlp:1.49.0")

    // Testing
    testImplementation(kotlin("test"))
    testImplementation("org.junit.jupiter:junit-jupiter:5.11.4")
}

tasks.test {
    useJUnitPlatform()
}

kotlin {
    jvmToolchain(25)
}
