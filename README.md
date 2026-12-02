# Observatorio Nacional de Anemia Infantil en el Perú

### Análisis estadístico y visualización interactiva de indicadores de anemia infantil – ENDES 2025

<p align="center">
  <img src="screenshots/portada_observatorio.png"
       alt="Portada del Observatorio Nacional de Anemia Infantil"
       width="100%">
</p>

---

## 1. Descripción del proyecto

El **Observatorio Nacional de Anemia Infantil en el Perú** es un proyecto desarrollado en R y Shiny que permite explorar, analizar y visualizar indicadores relacionados con la anemia infantil a partir de información de la Encuesta Demográfica y de Salud Familiar (ENDES) 2025.

Su propósito es transformar información estadística en visualizaciones interactivas que faciliten la exploración de indicadores, la identificación de patrones y la interpretación de esta problemática de salud pública.

## 2. Objetivos

- Analizar indicadores de anemia infantil en el Perú.
- Explorar su distribución según características demográficas y geográficas.
- Presentar información estadística mediante gráficos y tablas interactivas.
- Facilitar la interpretación de resultados para el análisis de la problemática.

## 3. Características del Observatorio

La aplicación Shiny integra herramientas de visualización y análisis estadístico para explorar diferentes dimensiones de la anemia infantil.

Entre sus componentes se encuentran:

- Indicadores generales.
- Análisis geográfico.
- Características de la población infantil.
- Clasificación por niveles de anemia.
- Análisis estadístico.
- Consulta de información y metodología.

## 4. Tecnologías utilizadas

| Tecnología | Aplicación |
|---|---|
| R | Procesamiento y análisis estadístico |
| RStudio | Entorno de desarrollo |
| Shiny | Desarrollo de la aplicación interactiva |
| tidyverse | Manipulación de datos |
| ggplot2 | Visualización estadística |
| Plotly | Gráficos interactivos |
| DT | Tablas interactivas |

## 5. Estructura del repositorio

```text
Observatorio_Anemia_Infantil2025/
│
├── dashboard_app/
│   ├── Actualizando_Observatorio2025.R
│   └── www/
│       ├── escudo_unica.png
│       ├── facultad_ciencias.jpg
│       └── nazca_marca_agua.png
│
├── .gitignore
└── README.md
```

Los directorios `data/`, `outputs/` y `R/` forman parte de la organización local del proyecto, pero no se distribuyen en este repositorio.

## 6. Aplicación principal

El archivo principal de la aplicación es:

`dashboard_app/Actualizando_Observatorio2025.R`

Los recursos gráficos e institucionales se encuentran en:

`dashboard_app/www/`

## 7. Disponibilidad y protección de los datos

Este repositorio contiene el código fuente de la aplicación Shiny del Observatorio Nacional de Anemia Infantil en el Perú.

Por razones de protección de la información y responsabilidad en su tratamiento, no se incluyen los microdatos originales de ENDES ni las bases procesadas en formatos CSV o RDS.

Estos archivos son recursos externos necesarios para ejecutar la aplicación con todos sus indicadores. Por ello, al clonar el repositorio, algunas secciones pueden aparecer sin información hasta disponer de los archivos correspondientes y autorizados.

La publicación del código permite revisar la programación, la estructura de la aplicación, sus componentes visuales y los procedimientos estadísticos implementados, sin distribuir las bases de datos.

## 8. Ejecución local

Para ejecutar la aplicación se requiere:

1. Tener instalado R y RStudio.
2. Instalar los paquetes utilizados por la aplicación.
3. Disponer de los archivos de datos necesarios y autorizados.
4. Mantener los archivos en las rutas esperadas por el código.
5. Abrir `Actualizando_Observatorio2025.R` desde RStudio.
6. Ejecutar la aplicación Shiny.

## 9. Autor

**Ricardo Manuel Vargas Quispe**

Estudiante de Estadística  
Universidad Nacional San Luis Gonzaga de Ica (UNICA)  
Ica – Perú, 2026

## 10. Consideraciones

Este proyecto tiene fines académicos y de análisis estadístico. La interpretación de sus resultados debe considerar las características metodológicas, el diseño muestral y las limitaciones de la ENDES.
