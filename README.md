# Observatorio Nacional de Anemia Infantil en el Perú

### ENDES 2025 · Universidad Nacional San Luis Gonzaga · Facultad de Ciencias

**Escuela Profesional de Estadística**\
Proyecto académico de análisis estadístico y visualización de
indicadores de anemia infantil.

------------------------------------------------------------------------

## Descripción

El **Observatorio Nacional de Anemia Infantil en el Perú -- ENDES 2025**
es un proyecto académico que utiliza microdatos de la Encuesta
Demográfica y de Salud Familiar (ENDES) 2025 para estudiar la
prevalencia de anemia en niñas y niños de **6 a 59 meses**.

Integra procesamiento de datos, construcción de indicadores, análisis de
encuestas complejas y visualización interactiva mediante **R y Shiny**.
Su propósito es facilitar la consulta de resultados nacionales y por
dominios geográficos y sociodemográficos, según la disponibilidad y
calidad de la información.

> Los resultados son estimaciones estadísticas descriptivas de la ENDES
> 2025. No establecen causalidad ni sustituyen las publicaciones
> oficiales del INEI.

## Objetivos

-   Estimar la prevalencia de anemia infantil en niñas y niños de 6 a 59
    meses.
-   Explorar diferencias por departamento, área de residencia, sexo y
    grupos de edad, cuando las variables estén disponibles y validadas.
-   Incorporar ponderaciones, estratos y conglomerados para respetar el
    diseño muestral complejo.
-   Comunicar resultados mediante tablas, gráficos y componentes
    interactivos.
-   Mantener trazabilidad entre microdatos, base analítica, scripts,
    resultados y dashboard.

## Fuente de datos

Fuente estadística: **Encuesta Demográfica y de Salud Familiar (ENDES)
2025**, producida por el Instituto Nacional de Estadística e Informática
(INEI).

Archivos utilizados en el flujo de procesamiento documentado:

  ---------------------------------------------------------------------------
  Archivo                                     Módulo Uso
  --------------------- ---------------------------- ------------------------
  `REC44_2025.dta`                                74 Registros infantiles y
                                                     variables de edad y
                                                     medición/clasificación
                                                     de anemia.

  `RECH0_2025.dta`                                64 Identificadores del
                                                     hogar y variables
                                                     geográficas y del diseño
                                                     muestral.
  ---------------------------------------------------------------------------

Los microdatos deben obtenerse desde los canales oficiales del INEI.
**No se incluyen en este repositorio**; respeta las condiciones de uso y
distribución de la fuente.

## Población y unidad de análisis

-   **Población:** niñas y niños de 6 a 59 meses.
-   **Unidad de análisis:** registro individual infantil.
-   **Periodo:** ENDES 2025.
-   **Cobertura:** nacional, con desagregaciones por departamento y
    otros dominios cuando la información sea válida.

## Indicador principal

**Prevalencia de anemia en niñas y niños de 6 a 59 meses.**

En la versión analítica final documentada, el indicador
`TIENE_ANEMIA_OMS` se deriva de la clasificación categórica `HW57A`:

  ------------------------------------------------------------------------
  Código de `HW57A`                        Indicador Interpretación
  --------------------- ---------------------------- ---------------------
  1, 2 o 3                                         1 Presenta anemia.

  4                                                0 Sin anemia.

  Otros códigos                                 `NA` No clasificable;
                                                     excluido del cálculo
                                                     binario.
  ------------------------------------------------------------------------

La prevalencia se expresa como porcentaje de la media ponderada del
indicador binario, considerando el diseño muestral complejo.

**Nota de trazabilidad:** el script inicial de preparación documenta
`HW57` y `HW56`, mientras que la documentación de la versión analítica
final y de la aplicación actualizada refiere `HW57A` y `HW56A`. No deben
considerarse equivalentes sin validar etiquetas y reglas en los
microdatos y diccionarios oficiales. Antes de publicar nuevas cifras,
debe mantenerse un único pipeline y una base analítica congelada.

## Metodología estadística

El análisis considera conglomerados, estratos y factores de ponderación
mediante el paquete `survey` de R. Incluye:

-   Estimación de medias y proporciones bajo el diseño complejo.
-   Errores estándar e intervalos de confianza del 95 %.
-   Estimaciones por dominios, manteniendo el diseño de encuesta.
-   Pruebas ajustadas al diseño, como el estadístico F de Rao--Scott,
    cuando corresponda.

La especificación documentada para la base analítica final utiliza
`CONGLOMERADO`, `ESTRATO` y `PESO_MUESTRAL`. El peso de dicha base ya
está escalado: **no debe dividirse nuevamente entre 1 000 000**.

## Resultado nacional de referencia

La documentación técnica del proyecto reporta para la versión analítica
final:

  Medida                                              Resultado
  -------------------------------- ----------------------------
  Prevalencia nacional                            **29,5551 %**
  Error estándar                     0,4654 puntos porcentuales
  IC del 95 %                          28,64281 % -- 30,46730 %
  Registros de la base analítica                         16 699
  Variables de la base analítica                             48
  Conglomerados                                           3 186
  Estratos                                                  240
  Estratos con una sola UPM                                  19

Son cifras de referencia de la versión documentada; deben reproducirse
contra la base, el objeto de diseño y los scripts versionados antes de
considerarse una publicación actualizada.

## Dashboard interactivo

La aplicación está desarrollada con **R Shiny**. El código de la versión
documentada contempla:

-   Panel de indicadores.
-   Comparación territorial por departamento.
-   Comparación por área de residencia.
-   Perfil por sexo y grupos de edad, si las variables están integradas.
-   Distribución de categorías de anemia.
-   Mapa interactivo.
-   Consulta tabular de la base.
-   Sección metodológica.

**Aplicación en línea:**
`Agregar aquí la URL pública de la aplicación Shiny cuando esté publicada`.

## Tecnologías

  Tecnología          Uso
  ------------------- ------------------------------------------------
  R / RStudio         Procesamiento y análisis estadístico.
  `dplyr`             Limpieza y transformación.
  `survey`            Análisis de encuestas complejas.
  `ggplot2`           Visualización estadística.
  `shiny` / `bslib`   Aplicación web.
  `DT`                Tablas interactivas.
  `plotly`            Gráficos interactivos.
  `leaflet` / `sf`    Visualización geográfica y datos espaciales.
  Git / GitHub        Control de versiones y publicación del código.

## Estructura recomendada del repositorio

Ajusta los nombres a los archivos y carpetas que efectivamente subas:

``` text
observatorio-anemia-endes-2025/
├── R/
│   └── Codigo_ENDES_2025.R
├── dashboard_app/
│   ├── app.R
│   └── www/
│       ├── escudo_unica.png
│       ├── facultad_ciencias.jpg
│       └── recursos_visuales/
├── data/
│   ├── raw/                 # Microdatos originales: no subir
│   └── processed/           # Publicar solo si está permitido
├── outputs/
│   ├── tablas/
│   ├── graficos/
│   └── resultados_finales/
├── docs/
│   ├── Documento_Tecnico_Investigacion.pdf
│   ├── Diccionario_Variables.docx
│   └── Ficha_Metodologica.docx
├── .gitignore
└── README.md
```

## Requisitos y ejecución

### Requisitos

-   R instalado (RStudio recomendado).
-   Microdatos ENDES 2025 obtenidos desde la fuente oficial y
    almacenados localmente, respetando sus condiciones de uso.
-   Paquetes de R requeridos por el script o la aplicación.

### Instalar paquetes

``` r
paquetes <- c(
  "shiny", "bslib", "ggplot2", "dplyr", "DT",
  "scales", "survey", "leaflet", "sf", "plotly"
)

instalar <- paquetes[
  !vapply(paquetes, requireNamespace, logical(1), quietly = TRUE)
]

if (length(instalar) > 0) {
  install.packages(instalar)
}
```

### Ejecutar la aplicación

Si el archivo principal está en `dashboard_app/app.R`, inicia desde la
raíz del proyecto:

``` r
shiny::runApp("dashboard_app")
```

La ejecución requiere que las rutas de datos y resultados coincidan con
la configuración del código utilizado.

### Procesamiento de datos

El script de preparación documentado es `Codigo_ENDES_2025.R`. Revisa
las rutas de entrada antes de ejecutarlo. El flujo descrito importa
archivos DTA, integra registros infantiles y del hogar, deriva
variables, filtra edades de 6 a 59 meses, construye el diseño de
encuesta y exporta bases y resultados.

## Documentación del proyecto

1.  **Documento Técnico de Investigación:** problema, objetivos,
    fuentes, procesamiento, metodología estadística y resultados.
2.  **Diccionario de Variables:** variables originales y derivadas,
    función y reglas de tratamiento.
3.  **Ficha Metodológica:** indicador, población, fuente, diseño
    muestral, cálculo y limitaciones.

Coloca las versiones que decidas publicar en `docs/`.

## Calidad y reproducibilidad

-   Conservar los microdatos originales sin modificarlos.
-   Registrar la versión y fecha de descarga de cada archivo.
-   Mantener una única versión validada del script y de la base
    analítica.
-   Verificar la correspondencia entre `HW57` y `HW57A` antes de
    actualizar resultados.
-   No volver a escalar `PESO_MUESTRAL` si ya está preparado en la base
    final.
-   Versionar conjuntamente código, tablas y documentación.
-   Contrastar los indicadores del dashboard con las salidas
    estadísticas.
-   Reportar intervalos de confianza y medidas de precisión.
-   No subir credenciales, archivos temporales, microdatos restringidos
    ni información sensible.

## Limitaciones

Las estimaciones dependen de la calidad de los microdatos, de la
clasificación de anemia aplicada y de la correcta especificación del
diseño muestral. Las comparaciones entre dominios deben interpretarse
considerando errores estándar e intervalos de confianza. Los resultados
son descriptivos y no permiten establecer causalidad por sí solos.

## Referencias

-   Instituto Nacional de Estadística e Informática (INEI). (2026).
    *Perú: Encuesta Demográfica y de Salud Familiar, ENDES 2025.
    Nacional y departamental.*\
    https://www.gob.pe/es/institucion/inei/informes-publicaciones/8284085-peru-demographic-and-family-health-survey-endes-2025
-   INEI. (2026). *ENDES 2025: conjunto de datos, diccionarios y
    documentación complementaria.*\
    https://www.datosabiertos.gob.pe/
-   Lumley, T. *survey: Analysis of Complex Survey Samples.*\
    https://r-survey.r-forge.r-project.org/pkgdown/docs/reference/index.html

## Autoría

**Ricardo Manuel Vargas Quispe**\
Estudiante de Estadística · Escuela Profesional de Estadística\
Facultad de Ciencias · Universidad Nacional San Luis Gonzaga\
Ica, Perú · 2026

------------------------------------------------------------------------

**Observatorio Nacional de Anemia Infantil en el Perú**\
*Estadística aplicada para comprender la salud infantil.*
