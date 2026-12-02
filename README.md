# Observatorio Nacional de Anemia Infantil en el Perú

### Análisis estadístico y visualización de indicadores de anemia infantil – ENDES 2025

## Descripción del proyecto

El Observatorio Nacional de Anemia Infantil en el Perú es un proyecto desarrollado en R y Shiny que permite explorar y visualizar indicadores relacionados con la anemia infantil a partir de información de la Encuesta Demográfica y de Salud Familiar (ENDES) 2025.

El proyecto busca facilitar la interpretación de información estadística mediante un dashboard interactivo, gráficos y herramientas de análisis.

## Objetivos

- Analizar indicadores de anemia infantil en el Perú.
- Explorar la distribución de la anemia según características demográficas.
- Presentar información estadística mediante visualizaciones interactivas.
- Facilitar la interpretación de los resultados para apoyar el análisis de la problemática.

## Tecnologías utilizadas

- R
- RStudio
- Shiny
- tidyverse
- ggplot2
- Plotly
- DT

## Estructura del proyecto

```text
OBSERVATORIO_ANEMIA_PERU/
│
├── dashboard_app/
│   ├── Actualizando_Observatorio2025.R
│   └── www/
│
├── R/
│
├── data/                 # Datos excluidos del repositorio
│
├── outputs/              # Resultados excluidos del repositorio
│
├── .gitignore
└── README.md
```

## Aplicación principal

El dashboard se encuentra en:

`dashboard_app/Actualizando_Observatorio2025.R`

Los recursos gráficos institucionales se encuentran en:

`dashboard_app/www/`

## Datos

Los microdatos originales y las bases procesadas de ENDES no se incluyen en este repositorio.

Se excluyen por razones de privacidad, protección de la información y control del tamaño del repositorio.

Para ejecutar la aplicación con sus indicadores completos se requiere disponer de los archivos de datos correspondientes y colocarlos en las rutas esperadas por el código.

## Ejecución

1. Instalar R y RStudio.
2. Instalar los paquetes requeridos por la aplicación.
3. Disponer localmente de las bases de datos necesarias.
4. Abrir el archivo `Actualizando_Observatorio2025.R` desde RStudio.
5. Ejecutar la aplicación Shiny.


### Disponibilidad de los datos

Este repositorio contiene el código fuente de la aplicación Shiny del Observatorio Nacional de Anemia Infantil en el Perú.

Por motivos de protección de datos y responsabilidad en el uso de la información, no se incluyen las bases de datos originales ni los archivos de procesamiento (`.csv`, `.rds`).

La aplicación requiere estos archivos externos para ejecutarse con todos sus indicadores. Por ello, al clonar el proyecto, algunas secciones pueden aparecer sin datos hasta disponer de archivos autorizados.

El repositorio permite revisar la estructura, programación, componentes visuales y procedimientos estadísticos implementados en el proyecto.

## Autor

**Ricardo Manuel Vargas Quispe**

Estudiante de Estadística  
Universidad Nacional San Luis Gonzaga de Ica  
Ica – Perú, 2026

## Nota

Este proyecto tiene fines académicos y de análisis estadístico. Los resultados deben interpretarse considerando las características metodológicas de la ENDES.
