# Sistema de Inteligencia Artificial — Plataforma Bariátrica
## Documentación Técnica v1.0 | 2026-02-20

---

## Arquitectura del Sistema

```
Flutter App
    |
    v
Spring Boot Backend (Java)
    |
    +---> [CAPA DETERMINISTICA] ─────────────────────────────────────────────+
    |         CandidacyEvaluationService (reglas IFSO 2022)                  |
    |         DropoutRiskScoringService (score numérico 0-100)               |
    |         HardStop rules (5 contraindicaciones absolutas)                 |
    |         Resultado determinístico: APTO / NO_APTO / PENDIENTE           |
    |                                                                         |
    +---> [ANONIMIZADOR] PatientContextAnonymizer ──────────────────────────>+
    |         nombre → PACIENTE_XXXXXXXX                                      |
    |         fechas → HACE_N_DIAS / HACE_N_MESES                            |
    |         distancias → rangos (MENOS_10KM ... MAS_100KM)                 |
    |         anonymization_verified = true                                   |
    |                                                                         |
    +---> [CAPA IA] Ollama (llama3:8b-instruct) — LOCAL ────────────────────>+
    |         Enriquecimiento contextual                                      |
    |         Sugerencia de estudios faltantes                               |
    |         Estrategia de retención                                         |
    |         Resumen clínico ejecutivo                                       |
    |         Metas gamificadas personalizadas                                |
    |                                                                         |
    +---> [MOTOR HIBRIDO] HybridDecisionEngine ─────────────────────────────>+
              applyAiOverrides(): IA agrega contexto, NO cambia decisión base  |
              confidence_score < 0.6 → escalado automático a revisión humana  |
              Discrepancia IA/Determinístico → PENDIENTE + revisión humana    |
              AiAuditService: log pre y post inferencia                        |
              Resultado final con deterministic_overrides[]                    |
```

---

## Principio Invariante — Reglas Java sobre IA

Las reglas determinísticas implementadas en el backend Java tienen **autoridad final absoluta** sobre cualquier resultado de la IA.

- La IA **nunca puede** cambiar un estado APTO a NO_APTO ni viceversa de forma autónoma.
- Si la IA discrepa con el resultado determinístico, el estado se eleva a **PENDIENTE** para revisión humana.
- Las contraindicaciones absolutas (5 reglas RULE_CONTRAIND_001 a 005) producen un **hard-stop**: la evaluación termina sin invocar a Ollama.
- Si Ollama no está disponible, el sistema **degrada gracefully**: evalúa usando solo reglas determinísticas y marca el resultado como PENDIENTE para revisión humana.

---

## Prompts del Sistema

### Fase 1 — Evaluación de Candidatura
| Archivo | Propósito | Status |
|---------|-----------|--------|
| `fase1/01_evaluacion_candidatura.md` | Evaluación inicial de candidatura bariátrica | Implementado |

### Fase 2 — Evaluación de Riesgos
| Archivo | Propósito | Status |
|---------|-----------|--------|
| `fase2/02_evaluacion_riesgos.md` | Evaluación de riesgos quirúrgicos y comorbilidades | Implementado |

### Fase 3 — Seguimiento Postoperatorio e IA Avanzada
| Archivo | Propósito | Status |
|---------|-----------|--------|
| `fase3/03_prediccion_abandono.md` | Predicción de riesgo de abandono del programa | Implementado |
| `fase3/04_resumen_clinico.md` | Resumen clínico ejecutivo pre-consulta | Implementado |
| `fase3/05_metas_gamificacion.md` | Metas personalizadas para sistema de gamificación | Implementado |

---

## Configuración de Ollama

### Requisitos de Sistema
- **CPU mínimo**: 16 GB RAM para llama3:8b-instruct (sin GPU)
- **CPU recomendado**: 32 GB RAM para mejor performance
- **GPU**: NVIDIA con 8+ GB VRAM para llama3:8b; 48+ GB para llama3:70b
- **Almacenamiento**: ~5 GB para llama3:8b-instruct

### Instalación
```bash
# Instalar Ollama
curl -fsSL https://ollama.com/install.sh | sh

# Descargar modelo
ollama pull llama3:8b-instruct

# Verificar modelo disponible
ollama list

# Iniciar servicio
systemctl enable --now ollama
# o manualmente:
ollama serve
```

### Parámetros de Inferencia Clínica
```
temperature:    0.1    (NUNCA superar 0.2 en contexto clínico)
top_p:          0.9
num_predict:    1024
repeat_penalty: 1.1
stream:         false  (SIEMPRE false en pipeline clínico)
```

### Variables de Entorno del Backend
```properties
# application.properties o application.yml
ollama.base-url=http://localhost:11434
ollama.model=llama3:8b-instruct
ollama.timeout.connect-seconds=5
ollama.timeout.read-seconds=120
ollama.circuit-breaker.enabled=true
ollama.circuit-breaker.failure-threshold=5
ollama.circuit-breaker.wait-duration-seconds=60

# Variables de entorno del sistema Ollama (antes de iniciar el servicio)
# OLLAMA_NUM_PARALLEL=2
# OLLAMA_KEEP_ALIVE=5m
# OLLAMA_MAX_LOADED_MODELS=1
```

### Health Check
```
GET /actuator/health/ollama

Respuesta UP:
{
  "status": "UP",
  "details": {
    "base_url": "http://localhost:11434",
    "model": "llama3:8b-instruct",
    "model_loaded": true,
    "response_ms": 342
  }
}

Respuesta OUT_OF_SERVICE (sistema degrada gracefully, backend sigue funcionando):
{
  "status": "OUT_OF_SERVICE",
  "details": {
    "degraded_mode": true,
    "fallback_behavior": "Evaluaciones determinísticas únicamente"
  }
}
```

**IMPORTANTE**: El estado OUT_OF_SERVICE de Ollama NO debe incluirse en los grupos de liveness/readiness de Actuator. El backend es funcional sin Ollama.

---

## Proceso de Actualización de Prompts

Los prompts son archivos Markdown cargados en tiempo de ejecución desde el directorio `ai/prompts/`. Para actualizar un prompt:

1. **Editar** el archivo `.md` correspondiente en `ai/prompts/faseN/`.
2. **Validar** manualmente el prompt con un caso de prueba usando `ollama run llama3:8b-instruct`.
3. **Verificar** que la respuesta JSON es parseable: `echo '...' | python3 -m json.tool`.
4. **Ejecutar** los tests de integración del módulo IA: `mvn test -pl backend -Dtest=OllamaAdapterIntegrationTest`.
5. **Hacer commit** con el mensaje `feat(ai): update prompt [nombre] — [razón del cambio]`.
6. **Reiniciar** el backend para recargar el prompt (no se requiere restart de Ollama).

Los prompts no requieren recompilación del backend si el cargado es dinámico. Se recomienda implementar `PromptLoader` con carga desde classpath y recarga en caliente via `/actuator/refresh` si se usa Spring Cloud Config.

---

## Evaluación de Calidad de Respuestas IA

### Métricas a Monitorear (via Micrometer / Actuator)
| Métrica | Descripción | Alerta si |
|---------|-------------|-----------|
| `bariatric.hybrid.hard_stop.total` | Cantidad de hard-stops por contraindicación | Tendencia inusual |
| `bariatric.hybrid.ai_escalation.total` | Evaluaciones enviadas a Ollama | Cayó a 0 (Ollama caído) |
| `bariatric.hybrid.ai_unavailable.total` | Fallos de conexión a Ollama | > 0 en producción |
| `bariatric.hybrid.evaluation.duration` | Latencia total de evaluación híbrida | p95 > 15s |
| `bariatric.dropout.risk.critico.total` | Pacientes en riesgo CRITICO | Cualquier incremento |

### Proceso de Evaluación Manual Periódica
1. Revisar mensualmente los casos con `confidence_score < 0.6`.
2. Comparar decisiones IA vs. decisiones del equipo clínico en casos de discrepancia.
3. Si la tasa de discrepancia supera el 15%, revisar el prompt correspondiente.
4. Validar que `deterministic_overrides` nunca está vacío en respuestas NO_APTO.
5. Verificar que `requires_human_review` es siempre `true` para evaluaciones de candidatura.

---

## Anonimización y Compliance GDPR / HIPAA

### Pipeline de Anonimización (PatientContextAnonymizer)

Todos los datos pasan por este pipeline ANTES de ser enviados a Ollama.

```
Datos Dominio (Patient, PatientAdherenceMetrics)
    |
    v
1. Reemplazar identificadores personales
   - nombre completo → PACIENTE_XXXXXXXX (8 chars UUID uppercase)
   - DNI / CUIL → eliminado
   - número historia clínica → eliminado
   - email, teléfono → eliminado

    |
    v
2. Transformar fechas absolutas → offsets relativos
   - "15/03/2025" → "HACE_11_MESES"
   - "próximo 20/03/2026" → "EN_1_MES"

    |
    v
3. Transformar distancias → rangos
   - "47 km" → "30_60KM"
   - "8 km" → "MENOS_10KM"

    |
    v
4. Verificación de completitud
   - Ningún campo contiene patrones de PII (regex scan)
   - Si se detecta PII potencial → abortar, lanzar AnonymizationException

    |
    v
5. Establecer anonymization_verified = true
   - SOLO PatientContextAnonymizer puede establecer este flag
   - OllamaAdapter verifica este flag antes de enviar la request
   - Si flag es false → lanzar IllegalStateException

    |
    v
Prompt enviado a Ollama (anonimizado)
```

### Reglas de Logging
- **NUNCA** loguear valores de campos de paciente, solo nombres de campos incluidos.
- **NUNCA** loguear el prompt completo en nivel INFO o superior.
- Los prompts completos solo se loguean en nivel TRACE y solo si `logging.level.com.bariatric.ai=TRACE`.
- Los logs de auditoría se escriben en `AiAuditService` con el `session_token` como clave de correlación.

### Auditoría Requerida
Para cada llamada a Ollama se registran dos eventos:
1. **Pre-inferencia**: `session_token`, `evaluation_type`, `included_field_names`, `timestamp_utc`
2. **Post-inferencia**: `session_token`, `processing_time_ms`, `confidence_score`, `requires_human_review`, `status_returned`

Los logs de auditoría deben retenerse por el período definido en la política de datos del programa (mínimo 5 años para datos clínicos).

### Checklist de Compliance por Request
Antes de cada llamada a Ollama verificar:
- [ ] `anonymization_verified = true` en el contexto
- [ ] Ningún valor de campo contiene nombre, DNI, fecha absoluta o dirección
- [ ] El `session_token` es un UUID único para esta request
- [ ] El log de auditoría pre-inferencia fue escrito
- [ ] El timeout de lectura es <= 120 segundos
- [ ] `stream = false`
- [ ] `temperature <= 0.2`

---

## Schemas y Ejemplos

| Archivo | Descripción |
|---------|-------------|
| `schemas/dropout_risk_schema.json` | JSON Schema completo para request/response de predicción de abandono |
| `examples/fase3_ejemplo_prediccion_abandono.json` | Ejemplo end-to-end de predicción de abandono con todos los pasos |
| `examples/fase3_ejemplo_resumen_clinico.json` | Ejemplo completo de resumen clínico ejecutivo al mes 12 postoperatorio |

---

## Clases Java del Módulo IA

```
infrastructure/ai/
├── HybridDecisionEngine.java          Motor híbrido principal (candidatura)
├── DropoutRiskPredictor.java          Pipeline predicción de abandono
├── RetentionStrategyEngine.java       Planes de retención por nivel de riesgo
├── OllamaAdapter.java                 Cliente HTTP a Ollama (async, circuit breaker)
├── OllamaHealthCheck.java             Actuator HealthIndicator para /actuator/health/ollama
├── CandidacyEvaluationService.java    Reglas IFSO 2022 (determinísticas)
├── DropoutRiskScoringService.java     Score determinístico de abandono (0-100)
├── AiAuditService.java                Log de auditoría pre/post inferencia
├── anonymizer/
│   ├── PatientContextAnonymizer.java  Pipeline de anonimización PII
│   └── AnonymizedPatientContext.java  Contexto anonimizado con metadata
└── scheduler/
    └── DropoutRiskScheduler.java      Scheduler semanal (@Scheduled) para todos los pacientes activos
```

---

## Notas de Operación

- Ollama debe estar corriendo localmente. **Nunca** enviar datos de pacientes a APIs externas.
- El modelo `llama3:8b-instruct` es el estándar para CPU. Solo usar `llama3:70b-instruct` si hay GPU disponible.
- La primera inferencia después de iniciar Ollama puede tardar hasta 60 segundos (carga del modelo). Las subsiguientes son más rápidas.
- Si `OLLAMA_KEEP_ALIVE=5m` está configurado, el modelo se descarga de memoria tras 5 minutos de inactividad. Considerar aumentar este valor en producción.
- El backend maneja la indisponibilidad de Ollama via Resilience4j CircuitBreaker. Si el circuit breaker está abierto, todas las evaluaciones caen al modo determinístico hasta que Ollama se recupere.
