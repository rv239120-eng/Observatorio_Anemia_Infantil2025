# Observatorio Nacional de Anemia Infantil en el Perú

### Análisis estadístico y visualización interactiva de indicadores de anemia infantil – ENDES 2025

<p align="center">
  <img src="dashboard_app/www/escudo_unica.png" width="120" alt="Escudo de la UNICA">
</p>

<p align="center">
  <strong>UNIVERSIDAD NACIONAL SAN LUIS GONZAGA DE ICA</strong><br>
  Facultad de Ciencias | Escuela Profesional de Estadística
</p>

---

## 1. Descripción del proyecto

El **Observatorio Nacional de Anemia Infantil en el Perú** es un proyecto desarrollado en R y Shiny que permite explorar, analizar y visualizar indicadores relacionados con la anemia infantil a partir de información de la Encuesta Demográfica y de Salud Familiar (ENDES) 2025.

Su propósito es transformar información estadística en visualizaciones interactivas que faciliten la exploración de indicadores, la identificación de patrones y la interpretación de esta problemática de salud pública.

## 2. Objetivos

- Analizar indicadores de anemia infantil en el Perú.
- Explorar la distribución de la anemia según características demográficas.
- Presentar información estadística mediante visualizaciones interactivas.
- Facilitar la interpretación de los resultados para apoyar el análisis de esta problemática.
- Incorporar herramientas de análisis estadístico y georreferenciación.

## 3. Vista previa de la aplicación

### Portada principal

<p align="center">
  <img src="screenshots/portada_observatorio.png" width="100%" alt="Portada del Observatorio Nacional de Anemia Infantil">
</p>

### Galería de módulos

**Resumen nacional**

<p align="center">
  <img src="screenshots/resumen_nacional.png" width="100%" alt="Módulo de resumen nacional">
</p>

**Georreferenciación de la anemia infantil**

<p align="center">
  <img src="screenshots/georreferenciacion.png" width="100%" alt="Mapa de georreferenciación de anemia infantil">
</p>

**Análisis estadístico**

<p align="center">
  <img src="screenshots/analisis_estadistico.png" width="100%" alt="Módulo de análisis estadístico">
</p>

## 4. Módulos de la aplicación

El observatorio cuenta con los siguientes módulos:

- **Inicio:** presentación general del observatorio.
- **Resumen nacional:** indicadores principales de anemia infantil.
- **Georreferenciación:** visualización territorial de indicadores por departamento.
- **Perfil infantil:** exploración de características de la población infantil.
- **Gravedad de anemia:** análisis de los niveles de anemia.
- **Análisis estadístico:** pruebas de asociación e interpretación de resultados.
- **Base de datos:** sección de consulta de información.
- **Metodología:** descripción de los criterios y procedimientos utilizados.

## 5. Tecnologías utilizadas

| Tecnología | Aplicación en el proyecto |
|---|---|
| R | Procesamiento y análisis estadístico |
| RStudio | Entorno de desarrollo |
| Shiny | Desarrollo de la aplicación interactiva |
| tidyverse | Manipulación y transformación de datos |
| ggplot2 | Visualización estadística |
| Plotly | Gráficos interactivos |
| DT | Tablas interactivas |

## 6. Estructura del proyecto

```text
OBSERVATORIO_ANEMIA_PERU/
│
├── dashboard_app/
│   ├── Actualizando_Observatorio2025.R
│   └── www/
│       ├── escudo_unica.png
│       ├── facultad_ciencias.jpg
│       └── nazca_marca_agua.png
│
├── screenshots/
│   ├── portada.png
│   ├── resumen_nacional.png
│   ├── georreferenciacion.png
│   └── analisis_estadistico.png
│
├── R/                     # Scripts auxiliares excluidos
├── data/                  # Bases de datos excluidas
├── outputs/               # Resultados excluidos
│
├── .gitignore
└── README.md
```

## 7. Aplicación principal

El archivo principal del proyecto es:

`dashboard_app/Actualizando_Observatorio2025.R`

Los recursos gráficos institucionales se encuentran en:

`dashboard_app/www/`

## 8. Disponibilidad de los datos

Este repositorio contiene el código fuente de la aplicación Shiny del Observatorio Nacional de Anemia Infantil en el Perú.

Por motivos de protección de datos y responsabilidad en el uso de la información, no se incluyen las bases de datos originales ni los archivos de procesamiento (`.csv`, `.rds`).

La aplicación requiere estos archivos externos para ejecutarse con todos sus indicadores. Por ello, al clonar el proyecto, algunas secciones pueden aparecer sin datos hasta disponer de archivos autorizados.

El repositorio permite revisar la estructura, programación, componentes visuales y procedimientos estadísticos implementados en el proyecto.

## 9. Ejecución del proyecto

Para ejecutar la aplicación localmente se requiere:

1. Instalar R y RStudio.
2. Instalar los paquetes requeridos por la aplicación.
3. Disponer localmente de los archivos de datos autorizados.
4. Abrir `Actualizando_Observatorio2025.R` desde RStudio.
5. Ejecutar la aplicación Shiny.

## 10. Autor

**Ricardo Manuel Vargas Quispe**

Estudiante de Estadística  
Universidad Nacional San Luis Gonzaga de Ica  
Facultad de Ciencias  
Ica – Perú, 2026

## 11. Nota

Este proyecto tiene fines académicos y de análisis estadístico. Los resultados deben interpretarse considerando las características metodológicas de la Encuesta Demográfica y de Salud Familiar (ENDES).
