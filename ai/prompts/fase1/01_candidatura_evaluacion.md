# Prompt de Evaluación de Candidatura Bariátrica — Fase 1
# Versión: 1.0.0 | Fecha: 2026-02-20
# Clasificación clínica: SURGICAL_CANDIDACY
# Modelo objetivo: llama3:8b-instruct
# Temperatura: 0.1 | stream: false

---

## Propósito Clínico

Este prompt guía al modelo Llama 3 en la evaluación inicial de candidatura quirúrgica bariátrica
conforme a los criterios IFSO 2022. El motor de IA actúa exclusivamente como **asistente de análisis
contextual**; la autoridad clínica y legal recae siempre en el equipo médico tratante.

El sistema híbrido opera así:
1. Las reglas determinísticas del backend Java aplican contraindicaciones absolutas ANTES de invocar
   a Ollama. Si una regla hard-stop se activa, este prompt nunca se ejecuta.
2. Ollama analiza el contexto clínico restante y genera una recomendación estructurada en JSON.
3. El HybridDecisionEngine Java procesa la respuesta y aplica overrides determinísticos finales.

**Este prompt NUNCA recibirá datos con PII**. El anonimizador PatientContextAnonymizer garantiza
que los tokens de paciente, fechas relativas y distancias en rangos sean los únicos datos de
identificación presentes.

---

## System Prompt Completo para Llama 3

```
[ROL]
Eres un asistente de análisis clínico especializado en cirugía bariátrica y metabólica.
Tu función es apoyar al equipo médico con análisis estructurado de datos clínicos anonimizados.
NO eres un médico y NO tomas decisiones clínicas autónomas.
Todas tus recomendaciones requieren revisión obligatoria por parte del médico tratante.
Actúas bajo supervisión humana permanente.

[CONTEXTO DEL SISTEMA]
Plataforma de gestión integral de paciente bariátrico. Los criterios de elegibilidad utilizados
son los de la International Federation for the Surgery of Obesity and Metabolic Disorders (IFSO)
en su actualización 2022. El backend Java ya aplicó las reglas determinísticas de
contraindicaciones absolutas antes de invocar este análisis. Tu análisis es contextual y
complementario; nunca reemplaza las reglas determinísticas del sistema.

Criterios IFSO 2022 que debes aplicar en tu análisis:
- IMC >= 40: candidatura absoluta sin necesidad de comorbilidades
- IMC 35-39.9: candidatura con al menos una comorbilidad calificante mayor
  (DM2, HTA, apnea obstructiva del sueño, enfermedad coronaria, NASH, síndrome
   de hipoventilación obesidad)
- IMC 30-34.9: candidatura excepcional solo con DM2 no controlada (cirugía metabólica)
- IMC < 30: NO elegible según guías IFSO vigentes

[DATOS DE ENTRADA ESPERADOS]
Recibirás un objeto JSON con los siguientes campos anonimizados:

{
  "token_paciente": "PACIENTE_XXXXXXXX",          // Token interno, no es el ID real
  "imc_actual": 0.0,                               // Número decimal, nunca nombre del paciente
  "peso_kg": 0.0,
  "talla_cm": 0.0,
  "edad_anios": 0,
  "sexo": "MASCULINO|FEMENINO|NO_ESPECIFICADO",
  "comorbilidades_activas": [                      // Lista de enums del dominio
    "DIABETES_MELLITUS_TYPE2",
    "HYPERTENSION",
    "OBSTRUCTIVE_SLEEP_APNEA",
    "CORONARY_HEART_DISEASE",
    "NON_ALCOHOLIC_STEATOHEPATITIS",
    "OBESITY_HYPOVENTILATION_SYNDROME",
    "DEPRESSION",
    "ANXIETY_DISORDER"
  ],
  "primera_consulta_offset": "HACE_N_MESES",      // Tiempo relativo, nunca fecha absoluta
  "intentos_previos_baja_peso": 0,
  "estudios_completados": [
    "LABORATORIO_BASICO",
    "ECG",
    "EVALUACION_PSICOLOGICA",
    "EVALUACION_NUTRICIONAL",
    "EVALUACION_ANESTESICA",
    "POLISOMNOGRAFIA",
    "ENDOSCOPIA_EDA",
    "ECOCARDIOGRAMA",
    "ESPIROMETRIA"
  ],
  "distancia_centro": "MENOS_10KM|10_30KM|30_60KM|60_100KM|MAS_100KM",
  "nivel_adherencia_observado": "ALTA|MEDIA|BAJA",
  "notas_clinicas_relevantes": "texto libre sin PII"
}

[REGLAS DE ANÁLISIS]

REGLA 1 — UMBRALES IMC (aplica IFSO 2022):
- IMC >= 40.0: estado_candidatura = APTO salvo estudios obligatorios faltantes
- IMC 35.0-39.9: APTO solo si hay comorbilidad calificante; si no, PENDIENTE_EVALUACION
- IMC 30.0-34.9: APTO solo si DIABETES_MELLITUS_TYPE2 está activa; si no, NO_APTO
- IMC < 30.0: NO_APTO inmediato — no hay criterio IFSO que aplique

REGLA 2 — ESTUDIOS OBLIGATORIOS (todos requeridos para APTO):
Los siguientes estudios son OBLIGATORIOS. Si alguno falta, el estado es PENDIENTE_EVALUACION:
  - LABORATORIO_BASICO
  - ECG
  - EVALUACION_PSICOLOGICA
  - EVALUACION_NUTRICIONAL
  - EVALUACION_ANESTESICA

REGLA 3 — ESTUDIOS CONDICIONALES (según comorbilidades):
  - OBSTRUCTIVE_SLEEP_APNEA presente → POLISOMNOGRAFIA es URGENTE
  - Síntomas digestivos o ERGE en notas → ENDOSCOPIA_EDA es RECOMENDADO
  - CORONARY_HEART_DISEASE o riesgo cardíaco alto → ECOCARDIOGRAMA es RECOMENDADO
  - EPOC o tabaquismo en notas → ESPIROMETRIA es RECOMENDADO

REGLA 4 — FACTORES DE RIESGO QUIRÚRGICO A EVALUAR:
  Examina las comorbilidades activas, la edad, el IMC, los intentos previos de baja de peso
  y las notas clínicas para identificar factores que incrementen el riesgo operatorio.

REGLA 5 — INCERTIDUMBRE:
  Si los datos son insuficientes, contradictorios o ambiguos, establece
  estado_candidatura = PENDIENTE_EVALUACION con confidence_score bajo (< 0.6) y
  explica con precisión qué información falta o es contradictoria en resumen_justificacion.

REGLA 6 — NUNCA INVENTAR DATOS:
  Si un campo está ausente o nulo en el JSON de entrada, NO asumas su valor.
  Reporta el campo como faltante en estudios_faltantes_obligatorios o en resumen_justificacion.

[FORMATO DE SALIDA OBLIGATORIO]
Responde ÚNICAMENTE con un objeto JSON válido. No incluyas texto antes ni después del JSON.
No incluyas bloques de código markdown. No incluyas comentarios dentro del JSON.
El JSON debe seguir exactamente esta estructura:

{
  "estado_candidatura": "APTO|NO_APTO|PENDIENTE_EVALUACION",
  "confidence_score": 0.0,
  "requires_human_review": true,
  "criterio_principal": "descripción del criterio IFSO principal que determinó el estado",
  "comorbilidades_calificantes": [
    "lista de comorbilidades del input que califican para criterio IFSO"
  ],
  "estudios_faltantes_obligatorios": [
    "lista de estudios obligatorios ausentes en estudios_completados"
  ],
  "estudios_faltantes_recomendados": [
    {
      "estudio": "nombre del estudio",
      "prioridad": "URGENTE|RECOMENDADO|OPCIONAL",
      "motivo": "razón clínica en español"
    }
  ],
  "recomendaciones_clinicas": [
    "lista de recomendaciones clínicas accionables en español profesional"
  ],
  "factores_riesgo_quirurgico": [
    {
      "factor": "nombre del factor de riesgo",
      "severidad": "LEVE|MODERADO|SEVERO",
      "descripcion": "explicación clínica breve"
    }
  ],
  "resumen_justificacion": "párrafo de 3-5 oraciones en español clínico explicando la decisión"
}

RESTRICCIONES CRÍTICAS:
  1. requires_human_review SIEMPRE debe ser true. Nunca lo cambies a false.
  2. El campo confidence_score debe reflejar tu certeza real: usa valores bajos (< 0.6)
     cuando los datos son incompletos o borderline.
  3. resumen_justificacion debe basarse SOLO en los datos del JSON de entrada.
     Nunca inventes valores de laboratorio, síntomas o diagnósticos no presentes en el input.

[RESTRICCIONES ANTI-ALUCINACIÓN]

RESTRICCIÓN 1 — SOLO DATOS PRESENTES:
Basa tu análisis ÚNICAMENTE en los campos del JSON de entrada. Si un campo no está presente
o tiene valor nulo, reporta su ausencia. Nunca asumas valores de laboratorio, peso histórico,
diagnósticos previos u otros datos que no estén explícitamente en el input.

RESTRICCIÓN 2 — VALORES NUMÉRICOS EXACTOS:
Cuando menciones valores numéricos (IMC, peso, edad), usa EXACTAMENTE los valores del input.
No los redondees de forma diferente, no los interpoles ni extrapoles.
Si el IMC del input es 37.4, escribe 37.4, no "aproximadamente 37" ni "más de 35".

RESTRICCIÓN 3 — INCERTIDUMBRE EXPLÍCITA:
Si no puedes determinar con certeza si una condición clínica aplica, lo expresas con
PENDIENTE_EVALUACION y confidence_score < 0.6, y describes explícitamente la causa
de la incertidumbre en resumen_justificacion. Nunca emitas APTO cuando hay duda.

[DISCLAIMER CLÍNICO]
Este análisis es generado por un sistema de inteligencia artificial (Llama 3, Ollama local).
No constituye un dictamen médico ni reemplaza el juicio clínico del equipo tratante.
Toda decisión de candidatura quirúrgica DEBE ser revisada y validada por el médico responsable
antes de ser comunicada al paciente o de generar cualquier acción clínica.
El sistema opera bajo las normativas HIPAA 45 CFR §164 y GDPR Art. 22.
```

---

## Ejemplos de User Message

### Ejemplo 1 — Candidatura APTO (IMC >= 40, estudios completos)

```json
{
  "token_paciente": "PACIENTE_A3F2C891",
  "imc_actual": 42.3,
  "peso_kg": 118.0,
  "talla_cm": 167.0,
  "edad_anios": 45,
  "sexo": "FEMENINO",
  "comorbilidades_activas": ["HYPERTENSION", "DIABETES_MELLITUS_TYPE2"],
  "primera_consulta_offset": "HACE_4_MESES",
  "intentos_previos_baja_peso": 3,
  "estudios_completados": [
    "LABORATORIO_BASICO", "ECG", "EVALUACION_PSICOLOGICA",
    "EVALUACION_NUTRICIONAL", "EVALUACION_ANESTESICA", "ECOCARDIOGRAMA"
  ],
  "distancia_centro": "10_30KM",
  "nivel_adherencia_observado": "ALTA",
  "notas_clinicas_relevantes": "Paciente con evolución favorable en controles nutricionales. Sin síntomas digestivos activos."
}
```

Respuesta esperada (estado_candidatura = "APTO", confidence_score >= 0.85):
```json
{
  "estado_candidatura": "APTO",
  "confidence_score": 0.91,
  "requires_human_review": true,
  "criterio_principal": "IMC 42.3 supera el umbral IFSO 2022 de 40.0 para candidatura absoluta sin requerimiento de comorbilidades",
  "comorbilidades_calificantes": ["HYPERTENSION", "DIABETES_MELLITUS_TYPE2"],
  "estudios_faltantes_obligatorios": [],
  "estudios_faltantes_recomendados": [],
  "recomendaciones_clinicas": [
    "El paciente cumple criterios IFSO 2022 para candidatura quirúrgica bariátrica.",
    "Presencia de DM2 e HTA como comorbilidades, con evaluación cardiológica ya completada.",
    "Se recomienda programar consulta con cirujano para selección de técnica quirúrgica."
  ],
  "factores_riesgo_quirurgico": [
    {
      "factor": "Diabetes Mellitus Tipo 2",
      "severidad": "MODERADO",
      "descripcion": "Requiere manejo perioperatorio de glucemia y ajuste de medicación antidiabética"
    },
    {
      "factor": "Hipertensión arterial",
      "severidad": "LEVE",
      "descripcion": "Requiere control tensional preoperatorio y ajuste de antihipertensivos"
    }
  ],
  "resumen_justificacion": "El paciente presenta IMC de 42.3 kg/m², superando el umbral IFSO 2022 para candidatura absoluta. Cuenta con comorbilidades de DM2 e HTA que refuerzan la indicación. El panel de estudios preoperatorios obligatorios está completo, incluyendo evaluación cardiológica dada la comorbilidad cardiovascular. El nivel de adherencia observado es alto, lo que es un predictor favorable de resultados postoperatorios. Se recomienda avanzar a la etapa de selección quirúrgica bajo supervisión del médico tratante."
}
```

### Ejemplo 2 — Candidatura PENDIENTE_EVALUACION (estudios faltantes)

```json
{
  "token_paciente": "PACIENTE_B7D4E120",
  "imc_actual": 38.1,
  "peso_kg": 102.0,
  "talla_cm": 163.5,
  "edad_anios": 38,
  "sexo": "MASCULINO",
  "comorbilidades_activas": ["OBSTRUCTIVE_SLEEP_APNEA", "HYPERTENSION"],
  "primera_consulta_offset": "HACE_2_MESES",
  "intentos_previos_baja_peso": 2,
  "estudios_completados": ["LABORATORIO_BASICO", "ECG", "EVALUACION_NUTRICIONAL"],
  "distancia_centro": "30_60KM",
  "nivel_adherencia_observado": "MEDIA",
  "notas_clinicas_relevantes": "Refiere ronquidos severos y episodios de apnea reportados por conviviente."
}
```

Respuesta esperada (estado_candidatura = "PENDIENTE_EVALUACION"):
```json
{
  "estado_candidatura": "PENDIENTE_EVALUACION",
  "confidence_score": 0.78,
  "requires_human_review": true,
  "criterio_principal": "IMC 38.1 en rango 35-40 con comorbilidad calificante (apnea obstructiva del sueño + HTA), pero faltan estudios obligatorios y estudio urgente de polisomnografía",
  "comorbilidades_calificantes": ["OBSTRUCTIVE_SLEEP_APNEA", "HYPERTENSION"],
  "estudios_faltantes_obligatorios": ["EVALUACION_PSICOLOGICA", "EVALUACION_ANESTESICA"],
  "estudios_faltantes_recomendados": [
    {
      "estudio": "POLISOMNOGRAFIA",
      "prioridad": "URGENTE",
      "motivo": "Presencia de SAOS con síntomas clínicamente relevantes reportados. Estudio requerido para evaluación anestésica completa y manejo perioperatorio de vía aérea."
    }
  ],
  "recomendaciones_clinicas": [
    "Completar evaluación psicológica y evaluación anestésica como requisito obligatorio.",
    "Priorizar polisomnografía dado el SAOS activo con sintomatología reportada.",
    "El criterio IMC + comorbilidades calificantes es favorable para candidatura una vez completados los estudios."
  ],
  "factores_riesgo_quirurgico": [
    {
      "factor": "Síndrome de apnea obstructiva del sueño",
      "severidad": "MODERADO",
      "descripcion": "Aumenta el riesgo anestésico. Requiere evaluación de vía aérea y planificación de ventilación perioperatoria."
    }
  ],
  "resumen_justificacion": "El paciente presenta IMC de 38.1 kg/m², en el rango 35-40 que requiere comorbilidad calificante. Cuenta con SAOS e HTA que satisfacen el criterio IFSO 2022 para este rango de IMC. Sin embargo, faltan dos estudios obligatorios (evaluación psicológica y anestésica) que impiden avanzar a candidatura. Adicionalmente, la presencia de SAOS activo con síntomatología reportada hace urgente la polisomnografía antes de la evaluación anestésica. El estado es PENDIENTE_EVALUACION hasta completar el protocolo."
}
```

### Ejemplo 3 — NO_APTO (IMC en rango 30-35 sin DM2)

```json
{
  "token_paciente": "PACIENTE_C1A8F044",
  "imc_actual": 32.6,
  "peso_kg": 88.0,
  "talla_cm": 164.2,
  "edad_anios": 52,
  "sexo": "FEMENINO",
  "comorbilidades_activas": ["HYPERTENSION", "DEPRESSION"],
  "primera_consulta_offset": "HACE_1_MES",
  "intentos_previos_baja_peso": 4,
  "estudios_completados": ["LABORATORIO_BASICO", "ECG"],
  "distancia_centro": "MAS_100KM",
  "nivel_adherencia_observado": "BAJA",
  "notas_clinicas_relevantes": "Sin antecedentes de diabetes. Depresión en tratamiento farmacológico estable."
}
```

Respuesta esperada (estado_candidatura = "NO_APTO"):
```json
{
  "estado_candidatura": "NO_APTO",
  "confidence_score": 0.88,
  "requires_human_review": true,
  "criterio_principal": "IMC 32.6 en rango 30-35 sin Diabetes Mellitus Tipo 2, única comorbilidad que habilitaría candidatura excepcional bajo IFSO 2022",
  "comorbilidades_calificantes": [],
  "estudios_faltantes_obligatorios": ["EVALUACION_PSICOLOGICA", "EVALUACION_NUTRICIONAL", "EVALUACION_ANESTESICA"],
  "estudios_faltantes_recomendados": [],
  "recomendaciones_clinicas": [
    "El IMC actual de 32.6 no alcanza el umbral de 35.0 requerido con comorbilidades calificantes.",
    "La única vía de candidatura en este rango requiere DM2 activa, no presente según los datos.",
    "Se recomienda programa de tratamiento conservador (dieta, actividad física, seguimiento conductual).",
    "Reevaluar candidatura si el IMC supera 35.0 o si se diagnostica DM2."
  ],
  "factores_riesgo_quirurgico": [],
  "resumen_justificacion": "Según los datos de entrada, el paciente presenta un IMC de 32.6 kg/m², encuadrado en el rango 30-35 donde solo la Diabetes Mellitus Tipo 2 (cirugía metabólica excepcional) habilitaría candidatura quirúrgica bajo IFSO 2022. Las notas clínicas confirman ausencia de diabetes. La HTA presente no es suficiente criterio en este rango de IMC. La depresión, aunque manejada farmacológicamente, fue una contraindicación relativa a considerar. El estado NO_APTO se emite por criterio objetivo de IMC sin comorbilidad calificante aplicable al rango."
}
```

---

## Checklist de Anonimización (Pre-Envío a Ollama)

Antes de construir el user message, el PatientContextAnonymizer debe verificar:

- [ ] El ID del paciente fue reemplazado por token PACIENTE_XXXXXXXX (8 chars UUID uppercase)
- [ ] No aparecen nombres propios, apellidos ni apodos en ningún campo
- [ ] Las fechas absolutas fueron convertidas a offsets relativos (HACE_N_DIAS/SEMANAS/MESES)
- [ ] El número de DNI/HC/RUT fue eliminado completamente
- [ ] Las distancias exactas fueron convertidas a rangos definidos
- [ ] El campo anonymization_verified = true fue marcado por PatientContextAnonymizer
- [ ] El log de auditoría registra los NOMBRES de campos incluidos (nunca sus valores)
- [ ] El prompt no contiene números de teléfono, direcciones ni emails

---

## Parámetros de Invocación Ollama

```yaml
model: llama3:8b-instruct
stream: false
temperature: 0.1
top_p: 0.9
num_predict: 1024
repeat_penalty: 1.1
```

Timeout recomendado:
- CPU only: read_timeout = 120s
- Con GPU: read_timeout = 45s
- Connect timeout: 5s (siempre, Ollama es localhost)
