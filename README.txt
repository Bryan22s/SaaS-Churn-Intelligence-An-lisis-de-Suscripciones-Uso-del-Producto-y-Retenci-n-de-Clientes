# SaaS Churn Intelligence: Análisis de Suscripciones, Uso del Producto y Retención de Clientes

## Contexto

Este proyecto analiza los datos de una empresa ficticia de **Software as a Service (SaaS)** que vende suscripciones a compañías de distintos sectores (FinTech, HealthTech, Cybersecurity, DevTools y EdTech).  

El dataset incluye información de:

- Cuentas de clientes (tamaño, industria, país).
- Suscripciones y MRR (Monthly Recurring Revenue).
- Uso de funcionalidades del producto.
- Tickets de soporte.
- Eventos de churn (cancelación).

El objetivo es simular el trabajo de un **Data Analyst en una empresa SaaS**, respondiendo preguntas clave sobre **ingresos recurrentes, churn y segmentos de riesgo**, y presentando los resultados en un dashboard ejecutivo en Power BI.

---

## Objetivo

El proyecto busca:

- Medir el **MRR total**, el **MRR churn** y el **revenue churn rate** mes a mes.
- Analizar el **churn de clientes (logo churn)** por periodo.
- Identificar **segmentos de alto riesgo** combinando tipo de plan e industria.
- Explorar la relación entre:
  - uso del producto,
  - experiencia de soporte,
  - y probabilidad de churn.
- Entrenar un **modelo básico de predicción de churn** para estimar qué cuentas tienen mayor probabilidad de abandonar el servicio.
- Construir un **dashboard en Power BI** que permita a perfiles de negocio (dirección, producto, customer success) explorar estos indicadores.

---

## Stack tecnológico

El proyecto utiliza herramientas comunes en entornos profesionales:

- **Python** (pandas, scikit-learn):  
  - Limpieza y preparación de datos.  
  - Creación de variables agregadas a nivel cuenta.  
  - Entrenamiento del modelo de churn.

- **PostgreSQL**:  
  - Almacenamiento relacional de las tablas.  
  - Cálculo de métricas de negocio mediante SQL (MRR, churn, uso, soporte).

- **DBeaver / pgAdmin**:  
  - Cliente SQL para ejecutar consultas y explorar la base de datos.

- **Power BI Desktop**:  
  - Construcción de un dashboard ejecutivo con páginas enfocadas en ingresos, segmentos, uso y soporte.

- **Git + GitHub**:  
  - Control de versiones y publicación del proyecto como parte del portafolio.

---

## Datos

El dataset proviene del proyecto **RavenStack – Synthetic SaaS Dataset (Multi-Table)** y se organiza en cinco tablas principales:

### 1. `accounts` – Cuentas de clientes

Información de cada cuenta (cliente B2B):

- `account_id`
- `account_name`
- `industry` (FinTech, HealthTech, Cybersecurity, DevTools, EdTech)
- `country`
- `company_size` / `seats` (tamaño de la empresa o nº de usuarios)
- `plan_tier` inicial (Basic, Pro, Enterprise)
- `signup_date`
- `is_trial`
- `churn_flag` (indicador si la cuenta ha churneado alguna vez)

### 2. `subscriptions` – Suscripciones y MRR

Datos de los contratos de suscripción:

- `subscription_id`
- `account_id`
- `plan_tier` (Basic, Pro, Enterprise)
- `mrr_amount` (Monthly Recurring Revenue)
- `contract_term`
- `start_date`
- `end_date`
- `churn_flag` (TRUE/FALSE)
- `auto_renew_flag`

Esta tabla es la base para calcular **MRR total, MRR churn y revenue churn rate**.

### 3. `feature_usage` – Uso del producto

Registra el uso del producto por suscripción:

- `usage_id`
- `subscription_id`
- `usage_date`
- `feature_name`
- `usage_count` (número de eventos/acciones)

Se utiliza para medir el **nivel de engagement** de cada cuenta con el producto.

### 4. `support_tickets` – Soporte al cliente

Información sobre tickets de soporte:

- `ticket_id`
- `account_id`
- `priority` (urgent, high, medium, low)
- `submitted_at`, `closed_at`
- `first_response_time_minutes`
- `resolution_time_hours`
- `satisfaction_score` (CSAT)

Permite analizar si los problemas reportados y la experiencia de soporte se relacionan con el churn.

### 5. `churn_events` – Eventos de churn

Registra eventos explícitos de churn:

- `churn_event_id`
- `account_id`
- `churn_date`
- `churn_type` (si aplica)
- Otros atributos asociados a la cancelación.

Esta tabla se usa para analizar el **logo churn** (número de cuentas que se dan de baja por mes).

---

## Proceso

El proyecto se desarrolló siguiendo un flujo de trabajo end-to-end:

### 1. Exploración y limpieza de datos (Python)

En notebooks de Python (`1_exploracion_limpieza.ipynb`):

- Carga de los CSV originales desde `data_raw/`.
- Conversión de columnas de fecha (`signup_date`, `start_date`, `end_date`, `usage_date`, `submitted_at`, `closed_at`, `churn_date`) a tipo datetime.
- Conversión de columnas booleanas (`churn_flag`, `is_trial`, `auto_renew_flag`, etc.) a tipo lógico.
- Revisión de valores nulos y decisiones simples de tratamiento (por ejemplo, rellenar `satisfaction_score` nulo como 0 en algunos análisis).
- Exportación de versiones limpias a `data_clean/`:
  - `accounts_clean.csv`
  - `subscriptions_clean.csv`
  - `feature_usage_clean.csv`
  - `support_tickets_clean.csv`
  - `churn_events_clean.csv`

### 2. Carga a PostgreSQL

En el notebook `02_carga_a_sql.ipynb`:

- Conexión a PostgreSQL mediante SQLAlchemy.
- Creación de la base de datos `ravenstack_saas`.
- Carga de las tablas limpias a la base:
  - `accounts`
  - `subscriptions`
  - `feature_usage`
  - `support_tickets`
  - `churn_events`

Esto permite trabajar con SQL en un entorno similar al empresarial.

### 3. Análisis de negocio con SQL

Se generaron varias consultas SQL para obtener métricas clave:

- **MRR total, MRR churn y revenue churn rate por mes**  
  A partir de `subscriptions` se calculó:
  - MRR total activo por mes (`mrr_start`).
  - MRR perdido por churn en ese mes (`mrr_churn`).
  - `revenue_churn_rate = mrr_churn / mrr_start`.

- **Logo churn (churn de clientes) por mes**  
  A partir de `churn_events` se contó el número de cuentas churned por mes.

- **Churn por plan e industria**  
  Combinando `subscriptions` + `accounts` se calcularon:
  - nº de cuentas churned por combinación `plan_tier` + `industry`.
  - total de cuentas en cada segmento.
  - tasa de churn (`churn_rate`) por segmento.

- **Uso del producto vs churn**  
  Se creó un agregado de uso por cuenta (suma de `usage_count` por `account_id`) y se comparó el uso medio entre cuentas churned y no churned.

- **Soporte vs churn**  
  Se agregaron, por cuenta:
  - número de tickets,
  - tiempo medio de resolución,
  - satisfacción promedio (CSAT),
  y se analizaron diferencias entre cuentas churned y no churned.

### 4. Dashboard ejecutivo en Power BI

Conexión directa desde Power BI a PostgreSQL (o a los CSV limpios) y construcción de un modelo de datos con relaciones:

- `accounts[account_id]` ↔ `subscriptions[account_id]`
- `accounts[account_id]` ↔ `support_tickets[account_id]`
- `accounts[account_id]` ↔ `churn_events[account_id]`
- `subscriptions[subscription_id]` ↔ `feature_usage[subscription_id]`

Se crearon medidas DAX para:

- `MRR Total`
- `MRR Churn`
- `Revenue Churn Rate`
- `Cuentas Totales`
- `Cuentas Churn`
- `Customer Churn Rate`

El dashboard se organizó en cuatro páginas:

1. **Resumen ejecutivo**  
   - Tarjetas con: MRR Total, MRR Churn, Revenue Churn Rate (~10 %) y Customer Churn Rate (~22 %).  
   - Gráfico de líneas: MRR Total vs MRR Churn por mes.  
   - Gráfico de barras: Customer Churn Rate por `plan_tier`.

2. **Segmentos de clientes**  
   - Tabla con: account_name, industry, country, plan_tier, churn_flag.  
   - Pie chart con distribución de cuentas por país (US concentra la mayoría).  
   - Barras de Customer Churn Rate por industria (DevTools, FinTech, HealthTech, EdTech, Cybersecurity).

3. **Uso del producto y churn**  
   - Slicers por industria y plan.  
   - Tabla por cuenta mostrando nº de eventos y churn_flag.  
   - Gráfico de barras con la suma de `usage_count` para cuentas churned vs no churned.

4. **Soporte y experiencia del cliente**  
   - Tabla por cuenta con nº de tickets, tiempo de respuesta promedio y satisfacción media.  
   - Doughnut chart con nº de tickets por prioridad (urgent, high, medium, low).  
   - Barras con número total de tickets por churn_flag.

### 5. Modelo de predicción de churn (Python)

En el notebook `03_modelo_churn.ipynb` se construyó un dataset agregado a nivel cuenta con:

- Variables categóricas:
  - `industry`
  - `country`
  - `plan_tier`
- Variables numéricas:
  - `seats`
  - `total_usage_count` (uso total del producto).
  - `ticket_count`
  - `avg_resolution_time`
  - `avg_csat`
- Variable objetivo:
  - `churn_flag` (0 = no churn, 1 = churn).

Se utilizó un pipeline de scikit-learn con:

- One-hot encoding para variables categóricas.
- Regresión logística como modelo base.
- División train/test al 80/20.

---

## Resultados y hallazgos principales

### 1. Evolución de MRR y revenue churn

- El **MRR total** crece desde valores cercanos a **4.7K** en enero 2023 hasta alrededor de **2.27M** en diciembre 2024.
- El **MRR churn** es bajo al inicio de la serie, pero aumenta de forma importante hacia finales de 2024, alcanzando más de **570K** en diciembre.
- El **revenue churn rate**:
  - Se mantiene casi nulo en los primeros meses de 2023.
  - Empieza a subir a partir del segundo semestre de 2023.
  - Presenta picos relevantes:
    - ~10.8 % en noviembre 2023.
    - ~25.3 % en diciembre 2024.
- Esto indica que, aunque los ingresos crecen, **la porción de MRR que se pierde cada mes se vuelve significativa al final del periodo**, lo cual es una señal de alerta para la sostenibilidad del crecimiento.

### 2. Churn de clientes (logo churn) por mes

- El nº de cuentas churned por mes crece progresivamente:
  - Desde 1–5 cuentas churned al inicio de 2023.
  - Hasta más de **100 cuentas** churned en diciembre 2024 (117 cuentas).
- La tendencia muestra claramente que **cada vez más clientes deciden cancelar** a medida que avanza el tiempo, lo que refuerza la necesidad de entender mejor las causas y segmentos de riesgo.

### 3. Churn por plan e industria

El análisis de combinación `plan_tier` + `industry` reveló segmentos con tasas de churn especialmente altas:

- Entre los segmentos con mayor churn rate:
  - **Pro – HealthTech**: ~38.9 %  
  - **Enterprise – Cybersecurity**: ~37.2 %  
  - **Basic – DevTools**: ~33.6 %  
  - **Enterprise – DevTools**: ~33.3 %  
  - **Pro – DevTools**: ~32.7 %  
  - **Basic – Cybersecurity**: ~31.6 %  
  - **Enterprise – HealthTech**: ~31.2 %

En contraste, algunos segmentos muestran tasas más contenidas:

- **Basic – EdTech**: ~18.4 %  
- Otros combos de FinTech y EdTech tienen churn alrededor del 25 %.

**Conclusión de segmento:**  
Los sectores **DevTools, HealthTech y Cybersecurity** muestran **tasas de churn especialmente elevadas**, tanto en planes Basic como Pro/Enterprise. Estos segmentos representan focos claros de intervención (revisión de pricing, funcionalidades, onboarding, soporte especializado, etc.).

### 4. Uso del producto vs churn

- El uso medio del producto (suma de `usage_count` por cuenta) fue:
  - Cuentas **no churned**: ~495 eventos de uso.
  - Cuentas **churned**: ~522 eventos de uso.

Es decir, **las cuentas que churnean no son necesariamente las de menor uso**; incluso muestran un nivel de uso ligeramente superior en promedio.

Interpretación posible:

- El churn no está asociado únicamente a “bajo engagement”.
- Es posible que:
  - Usuarios que usan mucho el producto sean más exigentes y, si no encuentran cierto valor (funciones clave, estabilidad, precio), decidan migrar.
  - Factores como **estrategia comercial, pricing o competencia** estén influyendo más que el mero volumen de uso.

### 5. Soporte vs churn

El análisis de tickets de soporte por cuenta arrojó:

- Nº medio de tickets:
  - No churn: ~4.08 tickets por cuenta.
  - Churn: ~4.00 tickets por cuenta.
- Tiempo medio de resolución:
  - No churn: ~36.5 horas.
  - Churn: ~35.5 horas.
- Satisfacción promedio (CSAT):
  - No churn: ~2.36.
  - Churn: ~2.41.

Las diferencias son mínimas, e incluso las cuentas churned parecen tener una satisfacción ligeramente mayor.  

Esto sugiere que, en este dataset:

- **No hay una evidencia clara de que soporte deficiente esté disparando el churn**.
- El soporte parece estar en niveles similares para cuentas que se quedan y las que se van.
- De nuevo, esto apunta a que el churn puede estar más relacionado con **ajustes de producto/mercado, pricing, competencia o estrategia comercial**.

### 6. Modelo de predicción de churn

El modelo de regresión logística entrenado sobre las variables agregadas a nivel cuenta obtuvo:

- **Accuracy total**: ~74 %.
- Para la clase **no churn (0)**:
  - Precision: 0.78
  - Recall: 0.92
  - F1-score: 0.85
- Para la clase **churn (1)**:
  - Precision: 0.25
  - Recall: 0.09
  - F1-score: 0.13

Interpretación:

- El modelo **acierta bien la clase mayoritaria (no churn)**, pero **tiene dificultades para identificar correctamente las cuentas que sí churnean** (recall muy bajo).
- Esto es típico de un problema con **clase desbalanceada** (muchas más cuentas que se quedan que cuentas que se van).
- Para uso real, sería necesario:
  - aplicar técnicas de balanceo (oversampling/undersampling),
  - ajustar umbrales de decisión,
  - o usar otros modelos más adecuados a la detección de la clase minoritaria.

Aun así, incluir este modelo en el proyecto demuestra capacidad para:

- preparar un dataset a nivel cuenta,
- construir un pipeline de ML,
- evaluar resultados y reconocer limitaciones.

---

## Conclusiones

1. **Crecimiento con riesgo**  
   - La empresa SaaS muestra un fuerte crecimiento de MRR, pero a partir de la segunda mitad del periodo el **revenue churn** aumenta de manera preocupante, alcanzando más del 25 % en el último mes analizado.
   - La combinación de **alto revenue churn** y **aumento del logo churn** al final de la serie indica que el crecimiento puede no ser sostenible si no se controlan las causas de cancelación.

2. **Segmentos críticos claros**  
   - Los planes **Pro y Enterprise** en industrias como **HealthTech, Cybersecurity y DevTools** presentan las tasas de churn más altas.
   - Estos segmentos deberían ser prioridad para:
     - investigaciones cualitativas (entrevistas con clientes),
     - revisión del encaje producto–mercado,
     - posibles ajustes de funcionalidades y modelo de precios.

3. **Uso y soporte no explican solos el churn**  
   - El hecho de que las cuentas churned tengan incluso **algo más de uso promedio** que las no churned indica que **el churn no está ligado únicamente a falta de engagement**.
   - Las métricas de soporte (nº de tickets, tiempos de resolución y CSAT) son muy similares entre ambos grupos, por lo que **no se ve una relación directa entre mala atención y churn** en este dataset.
   - Esto sugiere que otras dimensiones (estrategia, competencia, pricing, decisiones del cliente a nivel negocio) podrían ser los drivers principales.

4. **Modelo de churn como punto de partida**  
   - El modelo de regresión logística funciona como demostración técnica, pero:
     - clasifica bien quién se queda,
     - clasifica pobremente quién se va.
   - En un entorno real se recomendaría trabajar en:
     - mejorar la calidad y variedad de features,
     - balancear las clases,
     - evaluar modelos adicionales,
     - y usar el modelo más como **herramienta de priorización de cuentas en riesgo** que como oráculo perfecto.

---

## Próximos pasos

Algunas líneas de trabajo para futuras versiones del proyecto:

- Incorporar **análisis de cohortes de retención** por mes de alta de la cuenta.
- Analizar la evolución del **uso del producto en los meses previos al churn** (disminuciones fuertes podrían ser señales tempranas).
- Construir un **“health score” de cuenta** combinando uso, tickets y plan, y usarlo como input del modelo de churn.
- Experimentar con técnicas para **clases desbalanceadas** (SMOTE, ajustes de umbral, etc.) y modelos adicionales (árboles, random forest, gradient boosting).
- Publicar el dashboard en **Power BI Service** y enlazarlo desde el README.

