# ============================================================
# OBSERVATORIO NACIONAL DE ANEMIA INFANTIL EN EL PERÚ
# Universidad Nacional San Luis Gonzaga de Ica
# Facultad de Ciencias - Escuela Profesional de Estadística
# ============================================================
#
# ARCHIVOS QUE DEBEN ESTAR EN dashboard_app/www/:
#   escudo_unica.png        -> escudo (fondo transparente, mejor)
#   facultad_ciencias.jpg   -> foto de portada (la de la facultad)
#   nazca_marca_agua.png    -> marca de agua sutil en fondos claros
#   mapa_peru.png           -> (opcional) mapa decorativo del Perú
# ============================================================

# 1. PAQUETES -------------------------------------------------

paquetes <- c("shiny", "bslib", "ggplot2", "dplyr", "DT", "scales", "survey","leaflet","sf","plotly")

for (p in paquetes) {
  if (!requireNamespace(p, quietly = TRUE)) install.packages(p)
}

library(shiny)
library(bslib)
library(ggplot2)
library(dplyr)
library(DT)
library(scales)
library(survey)
library(leaflet)
library(sf)
library(plotly)
# 2. CONFIGURACIÓN --------------------------------------------

options(shiny.maxRequestSize = 50 * 1024^2)

# Detecta la raíz del proyecto desde dashboard_app o desde la raíz.
candidatas_raiz <- unique(normalizePath(
  c(getwd(), file.path(getwd(), "..")),
  winslash = "/", mustWork = FALSE
))
es_raiz_proyecto <- function(x) {
  dir.exists(file.path(x, "data")) && dir.exists(file.path(x, "outputs"))
}
coincidencias <- candidatas_raiz[vapply(candidatas_raiz, es_raiz_proyecto, logical(1))]
ruta_base <- if (length(coincidencias)) coincidencias[1] else normalizePath("..", winslash = "/", mustWork = FALSE)

ruta_tablas   <- file.path(ruta_base, "outputs", "tablas")
ruta_graficos <- file.path(ruta_base, "outputs", "graficos")

candidatas_datos <- c(
  file.path(ruta_base, "data", "processed", "base_anemia_2025_con_sexo.csv"),
  file.path(ruta_base, "data", "processed", "base_historica_anemia.csv"),
  file.path(ruta_base, "data", "processed", "base_estadistica_2025.csv")
)
rutas_validas <- candidatas_datos[file.exists(candidatas_datos)]
ruta_datos <- if (length(rutas_validas)) rutas_validas[1] else NA_character_

base_anemia <- NULL
if (!is.na(ruta_datos)) {
  base_anemia <- read.csv(ruta_datos, stringsAsFactors = FALSE)
}

# CARGAR MAPA DEPARTAMENTAL
ruta_mapa <- file.path(
  ruta_base,
  "data",
  "processed",
  "mapa_anemia_2025.rds"
)

mapa_anemia_app <- if (file.exists(ruta_mapa)) {
  readRDS(ruta_mapa)
} else {
  NULL
}

# Indicadores calculados con HW57A (nueva directriz OMS).
# Se recalculan desde la base analítica para evitar utilizar CSV antiguos
# construidos con HW57 (criterio anterior).
diseno_oms <- NULL
diseno_sexo <- NULL
resumen_oms <- NULL
gravedad_oms <- NULL
geografia_oms <- NULL
area_oms <- NULL
perfil_edad_oms <- NULL
n_validos_oms <- 0

if (!is.null(base_anemia) &&
    all(c("HW57A", "HV021", "HV022", "HV024", "HV025", "HV104") %in% names(base_anemia))) {

  base_anemia$HW57A <- suppressWarnings(as.numeric(base_anemia$HW57A))
  if ("PESO_MUESTRAL" %in% names(base_anemia)) {
    base_anemia$PESO_APP <- suppressWarnings(as.numeric(base_anemia$PESO_MUESTRAL))
  } else if ("HV005" %in% names(base_anemia)) {
    base_anemia$PESO_APP <- suppressWarnings(as.numeric(base_anemia$HV005)) / 1e6
  } else {
    base_anemia$PESO_APP <- NA_real_
  }

  base_anemia$TIENE_ANEMIA_OMS <- ifelse(
    base_anemia$HW57A %in% c(1, 2, 3), 1,
    ifelse(base_anemia$HW57A == 4, 0, NA_real_)
  )
  base_anemia$ESTADO_ANEMIA_OMS <- factor(
    base_anemia$HW57A,
    levels = c(1, 2, 3, 4, 9),
    labels = c(
      "Anemia severa",
      "Anemia moderada",
      "Anemia leve",
      "Sin anemia",
      "No clasificado"
    )
  )

  validos <- !is.na(base_anemia$TIENE_ANEMIA_OMS) &
    !is.na(base_anemia$HV021) & !is.na(base_anemia$HV022) &
    !is.na(base_anemia$HV024) & !is.na(base_anemia$HV025) &
    is.finite(base_anemia$PESO_APP) & base_anemia$PESO_APP > 0

  base_oms_app <- base_anemia[validos, , drop = FALSE]
  n_validos_oms <- nrow(base_oms_app)

  if (n_validos_oms > 0) {
    options(survey.lonely.psu = "adjust")
    diseno_oms <- survey::svydesign(
      ids = ~HV021, strata = ~HV022, weights = ~PESO_APP,
      data = base_oms_app, nest = TRUE
    )
    
    est <- survey::svymean(~TIENE_ANEMIA_OMS, diseno_oms)
    ci <- as.numeric(stats::confint(est))
    resumen_oms <- data.frame(
      prevalencia = as.numeric(stats::coef(est)[1]) * 100,
      inferior = ci[1] * 100,
      superior = ci[2] * 100,
      sin_anemia = (1 - as.numeric(stats::coef(est)[1])) * 100,
      n = n_validos_oms
    )
    base_oms_app$CLASIFICACION_OMS <- factor(
      base_oms_app$HW57A,
      levels = 1:4,
      labels = c("Severa", "Moderada", "Leve", "Sin anemia")
    )
    diseno_gravedad <- survey::svydesign(
      ids = ~HV021, strata = ~HV022, weights = ~PESO_APP,
      data = base_oms_app, nest = TRUE
    )
    # ESTIMACIONES DE GRAVEDAD E INTERVALOS DE CONFIANZA DEL 95 %
    
    grav <- survey::svymean(
      ~CLASIFICACION_OMS,
      diseno_gravedad,
      na.rm = TRUE
    )
    
    # Extraer estimaciones e intervalos de confianza
    estimaciones_gravedad <- as.numeric(stats::coef(grav))
    intervalos_gravedad <- stats::confint(grav)
    
    # Construir tabla de resultados
    gravedad_oms <- data.frame(
      Clasificacion = c("Severa", "Moderada", "Leve", "Sin anemia"),
      Porcentaje = estimaciones_gravedad * 100,
      LI = intervalos_gravedad[, 1] * 100,
      LS = intervalos_gravedad[, 2] * 100
    )
    
    # Ordenar las categorías para su presentación
    gravedad_oms$Clasificacion <- factor(
      gravedad_oms$Clasificacion,
      levels = c("Severa", "Moderada", "Leve", "Sin anemia")
    )

    base_oms_app$AREA_APP <- ifelse(
      as.character(base_oms_app$HV025) == "1", "Urbana",
      ifelse(as.character(base_oms_app$HV025) == "2", "Rural",
             as.character(base_oms_app$HV025))
    )
    diseno_area <- survey::svydesign(
      ids = ~HV021, strata = ~HV022, weights = ~PESO_APP,
      data = base_oms_app, nest = TRUE
    )
    area_oms <- tryCatch({
      
      a <- survey::svyby(
        ~TIENE_ANEMIA_OMS,
        ~AREA_APP,
        diseno_area,
        survey::svymean,
        vartype = "ci",
        na.rm = TRUE
      )
      
      data.frame(
        Area = as.character(a$AREA_APP),
        Porcentaje = as.numeric(a$TIENE_ANEMIA_OMS) * 100,
        LI = as.numeric(a$ci_l) * 100,
        LS = as.numeric(a$ci_u) * 100
      )
      
    }, error = function(e) {
      message("Error en prevalencia por área: ", e$message)
      NULL
    })

    # PREVALENCIA DE ANEMIA POR DEPARTAMENTO E IC 95 %
    geografia_oms <- tryCatch({
      
      g <- survey::svyby(
        ~TIENE_ANEMIA_OMS,
        ~HV024,
        diseno_oms,
        survey::svymean,
        vartype = "ci",
        na.rm = TRUE
      )
      
      data.frame(
        Departamento = as.character(g$HV024),
        Porcentaje = as.numeric(g$TIENE_ANEMIA_OMS) * 100,
        LI = as.numeric(g$ci_l) * 100,
        LS = as.numeric(g$ci_u) * 100
      )
      
    }, error = function(e) {
      message("Error en estimación departamental: ", e$message)
      NULL
    })
    # PREVALENCIA DE ANEMIA SEGÚN SEXO
    
    sexo_oms <- tryCatch({
      
      # Categoría de sexo: 1 = Niños, 2 = Niñas
      base_oms_app$SEXO_APP <- factor(
        as.character(base_oms_app$HV104),
        levels = c("1", "2"),
        labels = c("Niños", "Niñas")
      )

      # Diseño muestral específico para estimaciones y pruebas por sexo
      diseno_sexo <- survey::svydesign(
        ids = ~HV021,
        strata = ~HV022,
        weights = ~PESO_APP,
        data = base_oms_app,
        nest = TRUE
      )

      s <- survey::svyby(
        ~TIENE_ANEMIA_OMS,
        ~SEXO_APP,
        diseno_sexo,
        survey::svymean,
        vartype = "ci",
        na.rm = TRUE
      )
      
      data.frame(
        Sexo = as.character(s$SEXO_APP),
        Prevalencia = as.numeric(s$TIENE_ANEMIA_OMS) * 100,
        LI = as.numeric(s$ci_l) * 100,
        LS = as.numeric(s$ci_u) * 100
      )
      
    }, error = function(e) {
      message("Error en prevalencia por sexo: ", e$message)
      NULL
    })
    
    # Perfil por grupos de edad (meses), usando estimaciones ponderadas.
    if ("EDAD_MESES" %in% names(base_oms_app)) {
      base_oms_app$GRUPO_EDAD <- cut(
        suppressWarnings(as.numeric(base_oms_app$EDAD_MESES)),
        breaks = c(5, 11, 23, 35, 47, 59),
        labels = c("6–11 meses", "12–23 meses", "24–35 meses",
                   "36–47 meses", "48–59 meses"),
        include.lowest = TRUE
      )
      diseno_edad <- survey::svydesign(
        ids = ~HV021, strata = ~HV022, weights = ~PESO_APP,
        data = base_oms_app, nest = TRUE
      )
      perfil_edad_oms <- tryCatch({
        
        e <- survey::svyby(
          ~TIENE_ANEMIA_OMS,
          ~GRUPO_EDAD,
          diseno_edad,
          survey::svymean,
          vartype = "ci",
          na.rm = TRUE
        )
        
        data.frame(
          Grupo_edad = as.character(e$GRUPO_EDAD),
          Porcentaje = as.numeric(e$TIENE_ANEMIA_OMS) * 100,
          LI = as.numeric(e$ci_l) * 100,
          LS = as.numeric(e$ci_u) * 100
        )
        
      }, error = function(e) {
        message("Error en perfil por edad: ", e$message)
        NULL
      })
      # VALIDACIÓN DEL DISEÑO MUESTRAL
      
      validacion_diseno <- data.frame(
        Componente = c("Nacional", "Edad", "Sexo"),
        Conglomerado = rep("HV021", 3),
        Estrato = rep("HV022", 3),
        Ponderador = rep("PESO_APP", 3),
        Variable = rep("TIENE_ANEMIA_OMS", 3),
        Clasificacion = rep("OMS 2024 - HW57A", 3),
        Registros = rep(nrow(base_oms_app), 3)
      )
    }
  }
}


# TABLA DE PREVALENCIA DEPARTAMENTAL
departamentos <- c(
  "Amazonas", "Áncash", "Apurímac", "Arequipa", "Ayacucho",
  "Cajamarca", "Callao", "Cusco", "Huancavelica", "Huánuco",
  "Ica", "Junín", "La Libertad", "Lambayeque", "Lima",
  "Loreto", "Madre de Dios", "Moquegua", "Pasco", "Piura",
  "Puno", "San Martín", "Tacna", "Tumbes", "Ucayali"
)
tabla_geografia <- NULL

if (!is.null(geografia_oms) && nrow(geografia_oms) > 0) {
tabla_geografia <- geografia_oms %>%
  mutate(
    Codigo = as.integer(Departamento),
    Departamento = departamentos[Codigo],
    Ranking = rank(-Porcentaje, ties.method = "min")
  ) %>%
  arrange(Ranking) %>%
  select(
    Ranking,
    Departamento,
    Prevalencia = Porcentaje,
    LI,
    LS
  )
}
hay_mapa <- file.exists(file.path("www", "mapa_peru.png"))
hay_facultad <- file.exists(file.path("www", "facultad_ciencias.jpg"))


# 3. ESTILOS VISUALES -----------------------------------------

css <- "

:root {
  --vino: #650D19;
  --vino-oscuro: #3E0710;
  --vino-medio: #7B1022;
  --rojo: #A52A37;
}

html, body {
  background: #F4F5F7;
  font-family: 'Segoe UI', 'Inter', Arial, sans-serif;
  color: #252B36;
  margin: 0;
}

.container-fluid { padding: 0 !important; }

.app-container {
  display: flex;
  min-height: 100vh;
}

/* ---------- BARRA LATERAL ---------- */

.sidebar {
  width: 218px;
  min-width: 218px;
  position: sticky;
  top: 0;
  height: 100vh;
  background: linear-gradient(180deg, #7D1022 0%, #650D19 45%, #4A0912 100%);
  color: white;
  padding: 22px 10px 0;
  display: flex;
  flex-direction: column;
  overflow: hidden;
}

.brand {
  text-align: center;
  padding-bottom: 16px;
}

.brand img {
  width: 125px;
  height: auto;
  object-fit: contain;
  filter:
    drop-shadow(0 0 3px rgba(255,255,255,.98))
    drop-shadow(0 0 8px rgba(255,255,255,.72))
    drop-shadow(0 3px 6px rgba(0,0,0,.28));
}

.brand h3 {
  font-size: 30px;
  font-weight: 800;
  margin: 2px 0 0;
  color: white;
  letter-spacing: .8px;
  text-shadow:
    0 0 3px rgba(255,255,255,.95),
    0 0 9px rgba(255,255,255,.55);
}

.nav-menu { margin-top: 14px; }

.sidebar .nav-btn {
  display: block;
  width: 100%;
  text-align: left;
  color: white !important;
  background: transparent !important;
  border: none !important;
  box-shadow: none !important;
  border-radius: 10px;
  padding: 13px 14px;
  margin-bottom: 4px;
  font-size: 14px;
  font-weight: 500;
}

.sidebar .nav-btn i, .sidebar .nav-btn svg {
  width: 22px;
  margin-right: 12px;
  text-align: center;
  font-size: 16px;
}

.sidebar .nav-btn:hover {
  background: rgba(255,255,255,.14) !important;
}

.sidebar .nav-btn.active {
  background: #B3303E !important;
  font-weight: 600;
}

.sidebar-bottom {
  margin: auto -10px 0;
  height: 270px;
  position: relative;
  background:
    linear-gradient(180deg, rgba(74,9,18,.95) 0%, rgba(74,9,18,.25) 55%, rgba(60,8,16,.55) 100%),
    url('nazca_marca_agua.png') center bottom / cover no-repeat;
  display: flex;
  align-items: flex-end;
  justify-content: center;
  padding-bottom: 20px;
  font-size: 15px;
  font-weight: 500;
}

.sidebar-bottom i, .sidebar-bottom svg { margin-right: 8px; }

/* ---------- CONTENIDO ---------- */

.main-content {
  flex: 1;
  min-width: 0;
  display: flex;
  flex-direction: column;
  background: #F4F5F7;
}

.main-body { flex: 1; }

.page-pad { padding: 22px 26px; }

/* ---------- PORTADA (HERO) ---------- */

.hero {
  position: relative;
  height: 420px;
  overflow: hidden;
  isolation: isolate;
  background: #3E0710;
}

/* Imagen completa, más luminosa y sin tapar a las personas. */
.hero-photo {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
  object-fit: cover;
  object-position: center 10%;
  filter: brightness(1.20) contrast(1.04) saturate(1.08);
  z-index: 0;
}

/* Oscurece solo la franja inferior para facilitar la lectura del título. */
.hero::after {
  content: '';
  position: absolute;
  left: 0;
  right: 0;
  bottom: 0;
  height: 125px;
  background: linear-gradient(0deg,
    rgba(48,5,13,.78) 0%,
    rgba(48,5,13,.34) 68%,
    rgba(48,5,13,0) 100%);
  z-index: 1;
}

.hero-title {
  position: absolute;
  left: 26px;
  bottom: 18px;
  z-index: 2;
  color: white;
  max-width: 690px;
}

.hero-title h1 {
  font-size: 39px;
  font-weight: 800;
  line-height: 1.06;
  margin: 0 0 16px;
  color: white;
  text-shadow: 0 2px 8px rgba(0,0,0,.35);
}

.hero-title p {
  margin: 0;
  font-size: 17px;
  line-height: 1.45;
  border-left: 4px solid var(--rojo);
  padding-left: 18px;
  color: #FBEFF1;
}

.hero-badge {
  position: absolute;
  top: 18px; right: 20px;
  z-index: 3;
  background: var(--vino-medio);
  border: 2px solid rgba(255,255,255,.85);
  color: white;
  border-radius: 12px;
  padding: 11px 16px;
  display: flex;
  align-items: center;
  gap: 12px;
  font-size: 15px;
  line-height: 1.15;
  box-shadow: 0 4px 12px rgba(0,0,0,.25);
}

.hero-badge i, .hero-badge svg { font-size: 26px; }

/* ---------- HOJA BLANCA SOBRE LA PORTADA ---------- */

.sheet {
  position: relative;
  z-index: 4;
  margin-top: -20px;
  background: #FBFBFC;
  border-radius: 24px 24px 0 0;
  padding: 14px 22px 20px;
}

/* ---------- KPIs ---------- */

.kpi-grid {
  display: grid;
  grid-template-columns: 1fr 1fr 1fr 1fr;
  gap: 16px;
  margin-bottom: 16px;
}

.kpi {
  border-radius: 14px;
  padding: 18px 22px;
  min-height: 118px;
  display: flex;
  align-items: center;
  gap: 20px;
}

.kpi-icon { font-size: 44px; flex: 0 0 auto; }

.kpi h4 {
  font-size: 17px;
  font-weight: 700;
  margin: 0 0 2px;
  color: #1F2430;
}

.kpi > div:last-child {
  flex: 1 1 auto;
  min-width: 0;
}

.kpi h2 {
  font-size: clamp(27px, 2.6vw, 38px);
  font-weight: 800;
  margin: 0;
  line-height: 1.12;
  white-space: nowrap;
  letter-spacing: -0.7px;
}

.kpi small {
  display: block;
  font-size: 12px;
  line-height: 1.35;
  color: #3A4150;
  white-space: normal;
}

.kpi-red    { background: #FBE9EC; }
.kpi-red    .kpi-icon, .kpi-red h2    { color: #A31526; }
.kpi-green  { background: #E9F5EB; }
.kpi-green  .kpi-icon, .kpi-green h2  { color: #1F6B3B; }
.kpi-blue   { background: #E4F1FB; }
.kpi-blue   .kpi-icon, .kpi-blue h2   { color: #174E7A; }
.kpi-orange { background: #FEF2E4; }
.kpi-orange .kpi-icon, .kpi-orange h2 { color: #B04A12; }

/* ---------- PANELES ---------- */

.info-grid {
  display: grid;
  grid-template-columns: 1.1fr 1fr;
  gap: 24px;
  margin-bottom: 14px;
}

.panel {
  background: white;
  border: 1px solid #E7E9ED;
  border-radius: 14px;
  padding: 20px 24px;
  margin-bottom: 18px;
}

.panel h3 {
  color: var(--vino);
  font-size: 18px;
  font-weight: 800;
}

.panel p { font-size: 13.5px; line-height: 1.7; }

.panel-que {
  display: flex;
  align-items: center;
  gap: 22px;
  margin-bottom: 0;
  background: #F6F6F8;
}

.panel-que .mapa {
  flex: 0 0 150px;
  text-align: center;
  color: #D98C95;
  font-size: 90px;
  padding-right: 22px;
  border-right: 1px solid #D5D8DE;
}

.panel-que .mapa img { width: 120px; }

.panel-que h3 { margin: 0 0 6px; font-size: 21px; }
.panel-que p { font-size: 15px; line-height: 1.45; margin-bottom: 12px; }

.btn-unica {
  background: var(--vino-medio) !important;
  color: white !important;
  border: none !important;
  border-radius: 8px;
  padding: 11px 24px;
  font-size: 15px;
  font-weight: 600;
}

.btn-unica:hover { background: var(--vino) !important; }

.panel-fuente {
  background: #F6F6F8;
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 24px;
  margin-bottom: 0;
}

.panel-fuente .col-sep { border-left: 1px solid #D5D8DE; padding-left: 24px; }

.panel-fuente h3 {
  font-size: 21px;
  display: flex;
  align-items: center;
  gap: 12px;
  margin: 0 0 12px;
}

.panel-fuente h3 i, .panel-fuente h3 svg { font-size: 30px; }

.panel-fuente p { font-size: 14px; margin: 0 0 4px; }

/* ---------- MÓDULOS ---------- */

.section-title {
  color: var(--vino);
  font-size: 24px;
  font-weight: 800;
  margin: 8px 0 14px;
  display: flex;
  align-items: center;
  gap: 12px;
}

.module-grid {
  display: grid;
  grid-template-columns: repeat(7, minmax(0, 1fr));
  gap: 12px;
}

.module-card {
  background: white;
  border: 1px solid #E1E3E8;
  border-radius: 12px;
  padding: 16px 8px;
  text-align: center;
  min-height: 138px;
}

.module-card .m-icon { font-size: 30px; color: #A31526; }

.module-card h4 {
  color: #1F2430;
  font-weight: 800;
  font-size: 15px;
  margin: 8px 0 6px;
}

.module-card p {
  color: #5B6370;
  font-size: 12px;
  margin: 0;
  line-height: 1.35;
}

/* ---------- PIE ---------- */

.footer {
  background: var(--vino);
  color: white;
  padding: 18px 28px;
  font-size: 15px;
  display: flex;
  justify-content: space-between;
  align-items: center;
}

.footer i, .footer svg { margin-right: 10px; }

/* ---------- SUBPÁGINAS ---------- */

.institution-header {
  background: white;
  border-radius: 12px;
  padding: 14px 22px;
  margin-bottom: 14px;
  border-left: 5px solid var(--vino-medio);
}

.institution-header h3 { color: var(--vino); font-size: 17px; font-weight: 800; margin: 0; }
.institution-header p { margin: 3px 0 0; font-size: 12px; color: #626B78; }

/* ---------- RESPONSIVE ---------- */

@media (max-width: 1250px) {
  .module-grid { grid-template-columns: repeat(4, 1fr); }
  .info-grid { grid-template-columns: 1fr; }
}

@media (max-width: 1100px) {
  .kpi-grid { grid-template-columns: 1fr 1fr; }
  .hero-title h1 { font-size: 34px; }
}

@media (max-width: 750px) {
  .app-container { flex-direction: column; }
  .sidebar { width: 100%; min-width: 0; height: auto; position: static; }
  .sidebar-bottom { display: none; }
  .hero { height: 430px; }
  .hero-uni { left: 12px; right: 12px; top: 12px; }
  .hero-title { left: 14px; right: 14px; bottom: 14px; }
  .hero-title h1 { font-size: 27px; }
  .hero-badge { display: none; }
  .module-grid { grid-template-columns: 1fr 1fr; }
  .kpi-grid { grid-template-columns: 1fr; }
}


/* ---------- MARCA DE AGUA: LINEAS DE NAZCA ---------- */
/* Colocar nazca_marca_agua.png dentro de dashboard_app/www/. */
.sheet {
  background-color: #FBFBFC;
  background-image:
    linear-gradient(rgba(255,255,255,.62), rgba(255,255,255,.62)),
    url('nazca_marca_agua.png');
  background-repeat: no-repeat;
  background-size: cover;
  background-position: center 42%;
}

.panel,
.panel-que,
.panel-fuente {
  background-color: rgba(255,255,255,.96);
  background-image:
    linear-gradient(rgba(255,255,255,.76), rgba(255,255,255,.76)),
    url('nazca_marca_agua.png');
  background-repeat: no-repeat;
  background-size: cover;
  background-position: center;
}

/* Mantiene las tarjetas KPI limpias y con buen contraste. */
.kpi {
  background-image: none;
}

"


# 4. FUNCIONES AUXILIARES -------------------------------------

kpi <- function(clase, ico, titulo, valor, nota = NULL) {
  div(
    class = paste("kpi", clase),
    div(class = "kpi-icon", icon(ico)),
    div(
      h4(titulo),
      h2(valor),
      if (!is.null(nota)) tags$small(nota)
    )
  )
}

modulo <- function(ico, titulo, texto) {
  div(
    class = "module-card",
    div(class = "m-icon", icon(ico)),
    h4(titulo),
    p(texto)
  )
}

encabezado_pagina <- function() {
  div(
    class = "institution-header",
    h3("UNIVERSIDAD NACIONAL SAN LUIS GONZAGA DE ICA"),
    p("Facultad de Ciencias | Escuela Profesional de Estadística")
  )
}

pie <- div(
  class = "footer",
  div(icon("chart-column"),
      "Observatorio Nacional de Anemia Infantil   |   UNICA – Facultad de Ciencias"),
  div(icon("location-dot"), "Ica, Perú — 2025")
)


# 5. INTERFAZ ------------------------------------------------

ui <- fluidPage(
  
  theme = bs_theme(version = 5, bootswatch = "flatly"),
  
  tags$head(
    tags$style(HTML(css)),
    tags$title("Observatorio Nacional de Anemia Infantil - UNICA")
  ),
  
  div(
    class = "app-container",
    
    # BARRA LATERAL ------------------------------------------
    div(
      class = "sidebar",
      
      div(
        class = "brand",
        img(src = "escudo_unica.png"),
        h3("UNICA")
      ),
      
      div(
        class = "nav-menu",
        actionButton("inicio", tagList(icon("house"), "Inicio"),
                     class = "nav-btn active"),
        actionButton("resumen", tagList(icon("chart-column"), "Resumen nacional"),
                     class = "nav-btn"),
        actionButton("geografia", tagList(icon("location-dot"), "Georreferenciación"),
                     class = "nav-btn"),
        actionButton("perfil", tagList(icon("users"), "Perfil infantil"),
                     class = "nav-btn"),
        actionButton("gravedad", tagList(icon("droplet"), "Gravedad de anemia"),
                     class = "nav-btn"),
        actionButton("estadistico", tagList(icon("calculator"), "Análisis estadístico"),
                     class = "nav-btn"),
        actionButton("datos", tagList(icon("database"), "Base de datos"),
                     class = "nav-btn"),
        actionButton("metodologia", tagList(icon("book-open"), "Metodología"),
                     class = "nav-btn")
      ),
      
      div(
        class = "sidebar-bottom",
        span(icon("location-dot"), "Ica, Perú")
      )
    ),
    
    # CONTENIDO PRINCIPAL ------------------------------------
    div(
      class = "main-content",
      div(class = "main-body", uiOutput("contenido")),
      pie
    )
  ),
  
  # Marca el botón activo del menú
  tags$script(HTML("
    Shiny.addCustomMessageHandler('activar', function(id) {
      $('.sidebar .nav-btn').removeClass('active');
      $('#' + id).addClass('active');
    });
  "))
)


# 6. SERVIDOR ------------------------------------------------

server <- function(input, output, session) {
  seccion <- reactiveVal("inicio")
  
  # NAVEGACIÓN
  observeEvent(input$inicio,      seccion("inicio"))
  observeEvent(input$resumen,     seccion("resumen"))
  observeEvent(input$geografia,   seccion("geografia"))
  observeEvent(input$perfil,      seccion("perfil"))
  observeEvent(input$gravedad,    seccion("gravedad"))
  observeEvent(input$estadistico, seccion("estadistico"))
  observeEvent(input$datos,       seccion("datos"))
  observeEvent(input$metodologia, seccion("metodologia"))
  
  # BOTÓN ACTIVO
  observe({
    session$sendCustomMessage("activar", seccion())
  })
  # MAPA INTERACTIVO DE ANEMIA INFANTIL
  output$mapa_anemia <- renderLeaflet({
    
    req(!is.null(mapa_anemia_app))
    
    paleta <- colorNumeric(
      palette = c("#F8E8E9", "#D98C96", "#A83245", "#650D19"),
      domain = mapa_anemia_app$Prevalencia
    )
    
    leaflet(mapa_anemia_app) %>%
      
      addTiles(
        urlTemplate = "https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png",
        attribution = '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors'
      ) %>%
      
      addPolygons(
        fillColor = ~paleta(Prevalencia),
        fillOpacity = 0.85,
        color = "#FFFFFF",
        weight = 1,
        
        label = ~paste0(
          NAME_1,
          " | Prevalencia: ",
          round(Prevalencia, 2),
          "%",
          " | IC 95%: ",
          round(LI, 2),
          "% - ",
          round(LS, 2),
          "%"
        ),
        
        highlightOptions = highlightOptions(
          weight = 3,
          color = "#650D19",
          fillOpacity = 0.95,
          bringToFront = TRUE
        )
      ) %>%
      
      addLegend(
        position = "bottomright",
        pal = paleta,
        values = ~Prevalencia,
        title = "Prevalencia (%)",
        opacity = 0.9
      )
  })
  
  # CONTENIDO DINÁMICO
  output$contenido <- renderUI({
    
    pagina <- seccion()
    
    # PORTADA -----------------------------------------------
    
    if (pagina == "inicio") {
      
      tagList(
        
        # HERO
        div(
          class = "hero",
          if (hay_facultad) img(src = "facultad_ciencias.jpg", class = "hero-photo"),
          
          div(
            class = "hero-badge",
            icon("chart-column"),
            div("Observatorio", br(), "UNICA")
          ),
          
          div(
            class = "hero-title",
            h1("Observatorio Nacional de", br(), "Anemia Infantil en el Perú"),
            p("Análisis estadístico de la anemia en niños de 6 a 59 meses",
              br(), "con base en la ENDES 2025.")
          )
        ),
        
        # HOJA BLANCA
        div(
          class = "sheet",
          
          div(
            class = "kpi-grid",
            kpi("kpi-red", "droplet", "Prevalencia nacional",
                if (!is.null(resumen_oms)) paste0(round(resumen_oms$prevalencia, 2), " %") else "Sin datos",
                if (!is.null(resumen_oms)) paste0("IC 95 %: ", round(resumen_oms$inferior, 2), " % – ", round(resumen_oms$superior, 2), " %") else NULL),
            kpi("kpi-green", "users", "Sin anemia",
                if (!is.null(resumen_oms)) paste0(round(resumen_oms$sin_anemia, 2), " %") else "Sin datos"),
            kpi("kpi-blue", "building", "Área urbana",
                if (!is.null(area_oms) && "Urbana" %in% area_oms$Area) paste0(round(area_oms$Porcentaje[area_oms$Area == "Urbana"][1], 2), " %") else "N/D"),
            kpi("kpi-orange", "house-chimney", "Área rural",
                if (!is.null(area_oms) && "Rural" %in% area_oms$Area) paste0(round(area_oms$Porcentaje[area_oms$Area == "Rural"][1], 2), " %") else "N/D")
          ),
          
          div(
            class = "info-grid",
            
            div(
              class = "panel panel-que",
              div(
                class = "mapa",
                if (hay_mapa) img(src = "mapa_peru.png") else icon("map-location-dot")
              ),
              div(
                h3("¿Qué es el Observatorio?"),
                p("Plataforma de análisis y visualización interactiva que monitorea la anemia infantil en el Perú 2025, identificando su magnitud, distribución territorial y principales características."),
                actionButton("ir_resumen2", tagList("Explorar indicadores", icon("arrow-right")),
                             class = "btn-unica")
              )
            ),
            
            div(
              class = "panel panel-fuente",
              div(
                h3(icon("database"), "Fuente de información"),
                p(strong("ENDES 2025")),
                p("Encuesta Demográfica y de Salud Familiar (INEI)")
              ),
              div(
                class = "col-sep",
                h3(icon("users"), "Población de estudio"),
                p("Niños y niñas de", br(), "6 a 59 meses")
              )
            )
          ),
          
          h3(class = "section-title", icon("layer-group"), "Módulos del Observatorio"),
          
          div(
            class = "module-grid",
            modulo("chart-column", "Resumen nacional", "Principales indicadores de la anemia"),
            modulo("location-dot", "Georreferenciación", "Mapa de prevalencia por departamento"),
            modulo("face-smile", "Perfil infantil", "Análisis por sexo y edad"),
            modulo("droplet", "Gravedad de anemia", "Leve, moderada y severa"),
            modulo("calculator", "Análisis estadístico", "Estimaciones e intervalos de confianza"),
            modulo("database", "Base de datos", "Consulta y descarga de información"),
            modulo("book-open", "Metodología", "Diseño muestral, variables y definiciones")
          )
        )
      )
    }
    
    
    # RESUMEN NACIONAL ---------------------------------------
    
    else if (pagina == "resumen") {
      
      div(
        class = "page-pad",
        encabezado_pagina(),
        h2(class = "section-title", "Resumen nacional"),
        p("Indicadores principales de anemia infantil en el Perú."),
        div(
          class = "kpi-grid",
          kpi("kpi-red", "droplet", "Prevalencia",
              if (!is.null(resumen_oms)) paste0(round(resumen_oms$prevalencia, 2), " %") else "Sin datos",
              if (!is.null(resumen_oms)) paste0("IC 95 %: ", round(resumen_oms$inferior, 2), " % – ", round(resumen_oms$superior, 2), " %") else NULL),
          kpi("kpi-green", "users", "Sin anemia",
              if (!is.null(resumen_oms)) paste0(round(resumen_oms$sin_anemia, 2), " %") else "Sin datos"),
          kpi("kpi-blue", "building", "Urbana",
              if (!is.null(area_oms) && "Urbana" %in% area_oms$Area) paste0(round(area_oms$Porcentaje[area_oms$Area == "Urbana"][1], 2), " %") else "N/D"),
          kpi("kpi-orange", "house-chimney", "Rural",
              if (!is.null(area_oms) && "Rural" %in% area_oms$Area) paste0(round(area_oms$Porcentaje[area_oms$Area == "Rural"][1], 2), " %") else "N/D")
        ),
        div(
          class = "panel",
          h3("Intervalo de confianza"),
          if (!is.null(resumen_oms)) {
            tagList(
              p(paste0("Prevalencia ponderada: ", round(resumen_oms$prevalencia, 2), " %.")),
              p(paste0("IC 95 %: ", round(resumen_oms$inferior, 2), " % – ", round(resumen_oms$superior, 2), " %.")),
              p(paste0("Registros válidos: ", format(resumen_oms$n, big.mark = ","), ".")),
              p("Clasificación utilizada: HW57A, nueva directriz OMS.")
            )
          } else {
            p("No se pudieron calcular los indicadores. Verifique la base y las variables del diseño muestral.")
          }
        )
      )
    }
    
    
    # GEOGRAFÍA ----------------------------------------------
    
    else if (pagina == "geografia") {
      
      div(
        class = "page-pad",
        encabezado_pagina(),
        h2(class = "section-title", "Distribución geográfica"),
        p("Distribución departamental de la prevalencia de anemia infantil."),
        
        div(
          class = "panel",
          h3("Prevalencia ponderada por departamento"),
          plotlyOutput("grafico_geografia", height = "520px"),
          
          h3("Mapa interactivo de anemia infantil"),
          p("Explora los departamentos y consulta sus indicadores."),
          
          if (!is.null(mapa_anemia_app)) {
            leafletOutput("mapa_anemia", height = "650px")
          } else {
            p("No se encontró el archivo del mapa departamental.")
          },
          hr(),
          
          h3("Ranking departamental de anemia infantil 2025"),
          
          p("Prevalencia ponderada e intervalos de confianza del 95 %."),
          
          DTOutput("tabla_geografia")
        )
      )
    }
    
    # PERFIL INFANTIL ----------------------------------------
    
    else if (pagina == "perfil") {
      
      div(
        class = "page-pad",
        encabezado_pagina(),
        h2(class = "section-title", "Perfil infantil"),
        div(
          class = "panel",
          h3("Prevalencia de anemia según grupo de edad"),
          p("Estimaciones ponderadas por grupos de edad en meses, según HW57A."),
          plotlyOutput("grafico_perfil_edad", height = "420px"),
          h3("Prevalencia de anemia según sexo"),
          p("Estimaciones ponderadas según clasificación OMS 2024 (HW57A)."),
          plotlyOutput("grafico_sexo", height = "350px"),
          h3("Interpretación de resultados"),
          
          uiOutput("interpretacion_perfil"),
          
          hr(),
          
          h3("Nota metodológica"),
          
          p(
            "Las estimaciones consideran los factores de expansión, ",
            "estratos y unidades primarias de muestreo de ENDES 2025. ",
            "La clasificación de anemia utiliza la variable HW57A, ",
            "según los criterios OMS 2024."
          )
        )
      )
    }
    
    
    # GRAVEDAD -----------------------------------------------
    
    else if (pagina == "gravedad") {
      
      div(
        class = "page-pad",
        encabezado_pagina(),
        h2(class = "section-title", "Gravedad de anemia"),
        
        div(
          class = "panel",
          
          h3("Distribución según clasificación"),
          
          p(
            "Estimaciones ponderadas con HW57A, ",
            "según los criterios OMS 2024."
          ),
          
          # INDICADOR DESTACADO DE ANEMIA TOTAL
          
          if (!is.null(gravedad_oms)) {
            
            div(
              class = "kpi kpi-red",
              style = "max-width: 380px; margin: 18px 0 24px;",
              
              div(
                class = "kpi-icon",
                icon("droplet")
              ),
              
              div(
                h4("Prevalencia total de anemia"),
                
                h2(
                  paste0(
                    round(
                      sum(
                        gravedad_oms$Porcentaje[
                          gravedad_oms$Clasificacion %in%
                            c("Severa", "Moderada", "Leve")
                        ],
                        na.rm = TRUE
                      ),
                      2
                    ),
                    " %"
                  )
                ),
                
                tags$small(
                  "Niños y niñas de 6 a 59 meses"
                )
              )
            )
          },
          
          # GRÁFICO
          
          plotlyOutput(
            "grafico_gravedad",
            height = "440px"
          ),
          
          hr(),
          
          # INTERPRETACIÓN
          
          h3("Interpretación de resultados"),
          
          uiOutput("interpretacion_gravedad"),
          
          hr(),
          
          # NOTA METODOLÓGICA
          
          h3("Nota metodológica"),
          
          p(
            "La clasificación considera cuatro categorías: ",
            "anemia severa, moderada, leve y ausencia de anemia. ",
            "Las estimaciones utilizan los factores de expansión, ",
            "estratos y unidades primarias de muestreo de ENDES 2025, ",
            "mediante la variable HW57A. Los intervalos de confianza ",
            "del 95 % consideran el diseño muestral."
          )
        )
      )
    }
    
    # ANÁLISIS ESTADÍSTICO -----------------------------------
    
    else if (pagina == "estadistico") {
      
      div(
        class = "page-pad",
        encabezado_pagina(),
        h2(class = "section-title", "Análisis estadístico"),
        
        div(
          class = "panel",
          
          h3("Inferencia estadística"),
          p("Evaluación de asociaciones entre anemia infantil y características sociodemográficas."),
          
          h4("Pruebas de asociación"),
          p("Se utiliza la prueba Chi-cuadrado de Rao-Scott, considerando el diseño muestral de ENDES 2025."),
          
          tableOutput("tabla_pruebas"),
          
          hr(),
          
          h4("Interpretación estadística"),
          uiOutput("interpretacion_pruebas")
        )
      )
    }
    
      
    
    # BASE DE DATOS ------------------------------------------
    
    else if (pagina == "datos") {
      
      div(
        class = "page-pad",
        encabezado_pagina(),
        h2(class = "section-title", "Base de datos ENDES"),
        div(
          class = "panel",
          h3("Registros analíticos"),
          
          if (!is.null(base_anemia)) {
            tagList(
              p("Consulta la información y descarga la base de datos completa."),
              
              div(
                style = "display: flex; gap: 12px; margin-bottom: 18px;",
                
                downloadButton(
                  "descargar_base_csv",
                  "Descargar base completa (CSV)",
                  class = "btn-unica"
                ),
                
                downloadButton(
                  "descargar_base_excel",
                  "Descargar base completa (Excel)",
                  class = "btn-unica"
                )
              ),
              
              DTOutput("tabla_datos")
            )}
          else {
            p("No se encontró la base analítica en data/processed.")
          }
        )
      )
    }
    
    
    # METODOLOGÍA --------------------------------------------
    
    else {
      
      div(
        class = "page-pad",
        encabezado_pagina(),
        h2(class = "section-title", "Metodología"),
        div(
          class = "panel",
          
          h3("Fuente de información"),
          p("Encuesta Demográfica y de Salud Familiar (ENDES) 2025 - INEI."),
          
          h3("Población analizada"),
          p("Niños y niñas de 6 a 59 meses con clasificación válida de anemia y datos completos para el diseño muestral. Muestra analítica: 16,699 registros."),
          
          h3("Diseño muestral"),
          p("Se utiliza un diseño complejo de encuestas que incorpora las unidades primarias de muestreo (UPM), los estratos y los factores de expansión."),
          
          h3("Variables del diseño"),
          tags$ul(
            tags$li("Conglomerado o UPM: HV021."),
            tags$li("Estrato: HV022."),
            tags$li("Factor de expansión: PESO_MUESTRAL, derivado de HV005 / 1,000,000.")
          ),
          
          h3("Estimación estadística"),
          p("Las prevalencias se estiman mediante proporciones ponderadas utilizando el paquete survey de R. Los intervalos de confianza se calculan al 95 %, considerando el diseño muestral."),
          
          h3("Estratos con una sola UPM"),
          p("Se identificaron 19 estratos singleton. Se utilizó el método adjust como tratamiento principal y se realizó un análisis de sensibilidad comparándolo con average."),
          
          h3("Clasificación de anemia"),
          p("Se utiliza HW57A, clasificación correspondiente a la nueva directriz OMS. La variable HW57 corresponde al criterio anterior y no se mezcla con el indicador principal."),
          
          h3("Construcción del indicador de anemia"),
          p(
            "Se construye el indicador binario TIENE_ANEMIA_OMS a partir de HW57A: ",
            "los códigos 1 (severa), 2 (moderada) y 3 (leve) se consideran con anemia ",
            "(valor 1); el código 4 (sin anemia) se considera sin anemia (valor 0). ",
            "Los registros con código 9 (no clasificado) se consideran valores ",
            "faltantes y se excluyen del cálculo de prevalencia."
          ),
          
          h3("Precaución de interpretación"),
          p("Los resultados corresponden al análisis de ENDES 2025 para la población definida. Su interpretación debe considerar el diseño muestral y las limitaciones de la encuesta.")
        )
      )
    }
    
  })
  
  
  # El botón "Explorar indicadores" de la portada
  observeEvent(input$ir_resumen2, seccion("resumen"))
  
  # GRÁFICO DE PREVALENCIA SEGÚN SEXO
  output$grafico_sexo <- renderPlotly({
    
    req(!is.null(sexo_oms))
    req(nrow(sexo_oms) > 0)
    suppressWarnings({
    p<-ggplot(
      sexo_oms,
      aes(x = Sexo, y = Prevalencia, fill = Sexo)
    ) +
      
      geom_col(
        aes(
          text = paste0(
            "<b>Sexo:</b> ", Sexo,
            "<br><b>Prevalencia:</b> ", round(Prevalencia, 2), "%",
            "<br><b>IC 95 %:</b> ",
            round(LI, 2), "% - ", round(LS, 2), "%"
          )
        ),
        width = 0.5
      ) +
      
      geom_errorbar(
        aes(ymin = LI, ymax = LS),
        width = 0.15,
        linewidth = 0.8,
        color = "#252525"
      ) +
      
      geom_text(
        aes(
          y = LS,
          label = paste0(round(Prevalencia, 2), "%")
        ),
        nudge_x = 0.12,
        hjust = 0,
        fontface = "bold",
        size = 4,
        color = "#202020"
      ) +
      
      scale_fill_manual(
        values = c(
          "Niños" = "#7B1022",
          "Niñas" = "#C77B86"
        )
      ) +
      
      scale_x_discrete(
        expand = expansion(add = c(0.3, 0.7))
      ) +
      
      scale_y_continuous(
        expand = expansion(mult = c(0, 0.18))
      ) +
      
      labs(
        title = "Prevalencia de anemia según sexo",
        subtitle = "ENDES 2025 | Clasificación OMS 2024",
        x = NULL,
        y = "Prevalencia (%)"
      ) +
      
      theme_minimal(base_size = 14) +
      
      theme(
        legend.position = "none",
        plot.title = element_text(
          face = "bold",
          color = "#650D19"
        ),
        axis.text = element_text(
          color = "#343A40"
        )
      )
    suppressWarnings(
      ggplotly(p, tooltip = "text")
    ) %>%
      config(
        displayModeBar = FALSE
      )
    })
  })
    
  # GRÁFICO DE GRAVEDAD: nueva directriz OMS (HW57A)
  
  output$grafico_gravedad <- renderPlotly({
    
    req(!is.null(gravedad_oms))
    req(nrow(gravedad_oms) > 0)
    suppressWarnings({
    datos <- gravedad_oms
    
    # Etiquetas porcentuales
    datos$Etiqueta <- paste0(
      round(datos$Porcentaje, 2),
      "%"
    )
    
    # Altura de las etiquetas para evitar superposiciones
    datos$Posicion <- ifelse(
      datos$Porcentaje < 3,
      3.5,
      datos$LS + 1.2
    )
    
    p <- ggplot(
      datos,
      aes(
        x = Clasificacion,
        y = Porcentaje,
        fill = Clasificacion
      )
    )
      
      # Barras de prevalencia
    p <- p +
      geom_col(
        aes(
          text = paste0(
            "<b>Clasificación:</b> ", Clasificacion,
            "<br><b>Prevalencia:</b> ",
            round(Porcentaje, 2), "%",
            "<br><b>IC 95 %:</b> ",
            round(LI, 2), "% - ",
            round(LS, 2), "%"
          )
        ),
        width = 0.62
      ) +
      
      # Intervalos de confianza del 95 %
      geom_errorbar(
        aes(
          ymin = LI,
          ymax = LS
        ),
        width = 0.14,
        linewidth = 0.8,
        color = "#252525"
      ) +
      
      # Etiquetas porcentuales
      geom_text(
        aes(
          y = Posicion,
          label = Etiqueta
        ),
        color = "#252525",
        fontface = "bold",
        size = 4
      ) +
      
      # Colores institucionales y por clasificación
      scale_fill_manual(
        values = c(
          "Severa" = "#C51F2F",
          "Moderada" = "#E98B36",
          "Leve" = "#F7C95C",
          "Sin anemia" = "#32856A"
        )
      ) +
      
      # Escala vertical
      scale_y_continuous(
        limits = c(0, NA),
        expand = expansion(mult = c(0, 0.18))
      ) +
      
      labs(
        x = NULL,
        y = "Prevalencia ponderada (%)",
        title = "Distribución según gravedad de anemia",
        subtitle = "ENDES 2025 | Clasificación OMS 2024",
        caption = "Barras: estimaciones ponderadas | Líneas: intervalos de confianza del 95 %"
      ) +
      
      theme_minimal(base_size = 13) +
      
      theme(
        legend.position = "none",
        
        plot.title = element_text(
          face = "bold",
          color = "#650D19",
          size = 16
        ),
        
        plot.subtitle = element_text(
          color = "#555555",
          size = 11
        ),
        
        axis.text = element_text(
          color = "#343A40"
        ),
        
        panel.grid.major.x = element_blank(),
        
        plot.caption = element_text(
          color = "#555555",
          size = 9,
          hjust = 0.5
        )
      )
    
    suppressWarnings(
      ggplotly(p, tooltip = "text")
    ) %>%
      config(
        displayModeBar = FALSE
      )
    })
    
  })
  
  # INTERPRETACIÓN AUTOMÁTICA DE GRAVEDAD
  
  output$interpretacion_gravedad <- renderUI({
    
    req(!is.null(gravedad_oms))
    req(nrow(gravedad_oms) > 0)
    
    datos <- gravedad_oms[
      is.finite(gravedad_oms$Porcentaje),
    ]
    
    req(nrow(datos) > 0)
    
    # Identificar categorías
    anemia <- datos[
      as.character(datos$Clasificacion) %in%
        c("Severa", "Moderada", "Leve"),
    ]
    
    sin_anemia <- datos[
      as.character(datos$Clasificacion) == "Sin anemia",
    ]
    
    # Calcular prevalencia total
    total_anemia <- sum(
      anemia$Porcentaje,
      na.rm = TRUE
    )
    
    # Categoría de mayor prevalencia entre los tipos de anemia
    mayor_anemia <- anemia[
      which.max(anemia$Porcentaje),
    ]
    
    # Categoría de menor prevalencia entre los tipos de anemia
    menor_anemia <- anemia[
      which.min(anemia$Porcentaje),
    ]
    
    tagList(
      
      p(
        strong("Prevalencia total: "),
        "El ",
        strong(paste0(round(total_anemia, 2), "%")),
        " de la población infantil analizada presenta algún grado de anemia."
      ),
      
      p(
        strong("Categoría predominante: "),
        as.character(mayor_anemia$Clasificacion),
        " representa el ",
        round(mayor_anemia$Porcentaje, 2),
        "%."
      ),
      
      p(
        strong("Menor proporción: "),
        as.character(menor_anemia$Clasificacion),
        " representa el ",
        round(menor_anemia$Porcentaje, 2),
        "%."
      ),
      
      if (nrow(sin_anemia) > 0) {
        p(
          strong("Sin anemia: "),
          "El ",
          round(sin_anemia$Porcentaje[1], 2),
          "% de la población infantil no presenta anemia."
        )
      },
      
      p(
        em(
          "Las estimaciones son ponderadas y consideran el diseño ",
          "muestral de ENDES 2025. La clasificación describe la ",
          "distribución de anemia, pero no sustituye una evaluación clínica."
        )
      )
      
    )
  })
  
  # INTERACTIVA PREVALENCIA POR GRUPO DE EDAD
  output$grafico_perfil_edad <- renderPlotly({
    
    req(!is.null(perfil_edad_oms))
    suppressWarnings({
    perfil_edad_oms$Grupo_edad <- factor(
      perfil_edad_oms$Grupo_edad,
      levels = c(
        "6–11 meses", "12–23 meses", "24–35 meses",
        "36–47 meses", "48–59 meses"
      )
    )
    
    p <- ggplot(
      perfil_edad_oms,
      aes(x = Grupo_edad, y = Porcentaje)
    ) +
      
      # Barras con información emergente
      geom_col(
        aes(
          text = paste0(
            "<b>Grupo de edad:</b> ", Grupo_edad,
            "<br><b>Prevalencia:</b> ", round(Porcentaje, 2), "%",
            "<br><b>IC 95 %:</b> ",
            round(LI, 2), "% - ", round(LS, 2), "%"
          )
        ),
        fill = "#7B1022",
        width = 0.68
      ) +
      
      # Intervalos de confianza
      geom_errorbar(
        aes(ymin = LI, ymax = LS),
        width = 0.12,
        linewidth = 0.75,
        color = "#252525"
      ) +
      
      # Porcentajes al lado de las líneas negras
      geom_text(
        aes(
          y = LS,
          label = paste0(round(Porcentaje, 2), "%")
        ),
        nudge_x = 0.13,
        hjust = 0,
        vjust = 0.5,
        fontface = "bold",
        size = 4,
        color = "#202020"
      ) +
      
      scale_y_continuous(
        expand = expansion(mult = c(0, 0.18))
      ) +
      
      scale_x_discrete(
        expand = expansion(add = c(0.3, 0.8))
      ) +
      
      labs(
        x = "Grupo de edad",
        y = "Prevalencia ponderada (%)"
      ) +
      
      theme_minimal(base_size = 13) +
      
      theme(
        panel.grid.major.x = element_blank(),
        axis.text.x = element_text(
          angle = 0,
          hjust = 0.5
        )
      )
    
    suppressWarnings(
      ggplotly(p, tooltip = "text")
    ) %>%
      config(
        displayModeBar = FALSE
      )
    })
  })
  # INTERPRETACIÓN AUTOMÁTICA DEL PERFIL INFANTIL
  
  output$interpretacion_perfil <- renderUI({
    
    req(!is.null(perfil_edad_oms), !is.null(sexo_oms))
    
    # Identificar grupos de edad con mayor y menor prevalencia
    edad_valida <- perfil_edad_oms[
      is.finite(perfil_edad_oms$Porcentaje), ]
    
    sexo_valido <- sexo_oms[
      is.finite(sexo_oms$Prevalencia), ]
    
    req(nrow(edad_valida) > 0, nrow(sexo_valido) > 0)
    mayor_edad <- edad_valida[
      which.max(edad_valida$Porcentaje), ]
    
    menor_edad <- edad_valida[
      which.min(edad_valida$Porcentaje), ]
    
    # Identificar el sexo con mayor prevalencia
    mayor_sexo <- sexo_valido[
      which.max(sexo_valido$Prevalencia), ]
    
    menor_sexo <- sexo_valido[
      which.min(sexo_valido$Prevalencia), ]
    
    diferencia <- abs(
      mayor_sexo$Prevalencia - menor_sexo$Prevalencia
    )
    
    tagList(
      
      p(
        strong("Según el grupo de edad: "),
        "La mayor prevalencia se observa en ",
        strong(as.character(mayor_edad$Grupo_edad)),
        " (", round(mayor_edad$Porcentaje, 2), "%), mientras que ",
        "la menor corresponde a ",
        strong(as.character(menor_edad$Grupo_edad)),
        " (", round(menor_edad$Porcentaje, 2), "%)."
      ),
      
      p(
        strong("Según el sexo: "),
        "La prevalencia es mayor en ",
        strong(as.character(mayor_sexo$Sexo)),
        " (", round(mayor_sexo$Prevalencia, 2), "%), ",
        "con una diferencia descriptiva de ",
        round(diferencia, 2),
        " puntos porcentuales respecto a ",
        as.character(menor_sexo$Sexo), "."
      ),
      
      p(
        em(
          "Estas diferencias son descriptivas y no implican ",
          "por sí solas significancia estadística."
        )
      )
      
    )
  })
  
  # GRÁFICO DE PREVALENCIA PONDERADA POR DEPARTAMENTO
  
  output$grafico_geografia <- renderPlotly({
    
    req(!is.null(tabla_geografia))
    req(nrow(tabla_geografia) > 0)
    
    suppressWarnings({
      
      p <- ggplot(
        tabla_geografia,
        aes(
          x = reorder(Departamento, Prevalencia),
          y = Prevalencia,
          fill = Prevalencia
        )
      ) +
        
        geom_col(
          aes(
            text = paste0(
              "<b>Departamento:</b> ", Departamento,
              "<br><b>Prevalencia:</b> ", round(Prevalencia, 2), "%",
              "<br><b>IC 95 %:</b> ",
              round(LI, 2), "% - ", round(LS, 2), "%"
            )
          ),
          width = 0.72
        ) +
        
        geom_errorbar(
          aes(ymin = LI, ymax = LS),
          width = 0.15,
          linewidth = 0.55,
          color = "#252525"
        ) +
        
        geom_text(
          aes(
            y = LS - 1.0,
            label = paste0(round(Prevalencia, 2), "%")
          ),
          color = "#202020",
          size = 3.1,
          hjust = 1,
          fontface = "bold"
        ) +
        
        geom_hline(
          yintercept = resumen_oms$prevalencia,
          color = "#E31A1C",
          linetype = "dashed",
          linewidth = 0.8
        ) +
        
        scale_fill_gradientn(
          colors = c("#F7C95C", "#E98B36", "#C51F2F"),
          name = "Prevalencia",
          limits = c(20, 45),
          breaks = c(25, 30, 35, 40)
        ) +
        
        coord_flip() +
        
        scale_y_continuous(
          limits = c(0, 50),
          breaks = seq(0, 50, 10),
          expand = expansion(mult = c(0, 0.01))
        ) +
        
        labs(
          title = "Prevalencia de anemia infantil por departamento",
          subtitle = "ENDES 2025 | Clasificación OMS 2024",
          x = NULL,
          y = "Prevalencia (%)",
          caption = paste(
            "Barras: prevalencia ponderada | Líneas: IC del 95 %",
            "| Línea roja: prevalencia nacional"
          )
        ) +
        
        theme_minimal(base_size = 14) +
        
        theme(
          plot.title = element_text(
            face = "bold",
            size = 15,
            color = "#171717"
          ),
          plot.subtitle = element_text(
            size = 11,
            color = "#333333"
          ),
          axis.text.y = element_text(
            face = "bold",
            color = "#333333",
            size = 11
          ),
          axis.title.x = element_text(size = 12),
          panel.grid.major.y = element_blank(),
          panel.grid.minor = element_blank(),
          legend.position = "bottom",
          legend.title = element_text(size = 10),
          legend.text = element_text(size = 9),
          plot.caption = element_text(
            size = 9,
            color = "#111111",
            face = "bold",
            hjust = 0.5,
            margin = margin(t = 12)
          ),
          plot.margin = margin(10, 15, 10, 10)
        )
      
      ggplotly(p, tooltip = "text") %>%
        config(displayModeBar = FALSE)
      
    })
    
  })
  
  
  
  # PRUEBAS DE ASOCIACIÓN: CHI-CUADRADO DE RAO-SCOTT
  
  output$tabla_pruebas <- renderTable({
    
    resultados <- data.frame(
      Caracteristica = character(),
      Estadistico = numeric(),
      GL_numerador = numeric(),
      GL_denominador = numeric(),
      Valor_p = numeric(),
      stringsAsFactors = FALSE
    )
    
    ejecutar_prueba <- function(formula, diseno, nombre) {
      
      prueba <- tryCatch(
        survey::svychisq(
          formula,
          design = diseno,
          statistic = "F"
        ),
        error = function(e) {
          message("Error en prueba ", nombre, ": ", e$message)
          NULL
        }
      )
      
      if (is.null(prueba)) return(NULL)
      
      data.frame(
        Caracteristica = nombre,
        Estadistico = as.numeric(prueba$statistic),
        GL_numerador = as.numeric(prueba$parameter[1]),
        GL_denominador = as.numeric(prueba$parameter[2]),
        Valor_p = as.numeric(prueba$p.value)
      )
    }
    
    # Asociación entre anemia y sexo
    if (!is.null(diseno_sexo)) {
      resultado_sexo <- ejecutar_prueba(
        ~TIENE_ANEMIA_OMS + SEXO_APP,
        diseno_sexo,
        "Sexo"
      )

      if (!is.null(resultado_sexo)) {
        resultados <- rbind(resultados, resultado_sexo)
      }
    }
    
    # Asociación entre anemia y área de residencia
    if (exists("diseno_area")) {
      resultados <- rbind(
        resultados,
        ejecutar_prueba(
          ~TIENE_ANEMIA_OMS + AREA_APP,
          diseno_area,
          "Área de residencia"
        )
      )
    }
    
    # Asociación entre anemia y grupo de edad
    if (exists("diseno_edad")) {
      resultados <- rbind(
        resultados,
        ejecutar_prueba(
          ~TIENE_ANEMIA_OMS + GRUPO_EDAD,
          diseno_edad,
          "Grupo de edad"
        )
      )
    }
    
    if (nrow(resultados) == 0) {
      return(data.frame(
        Mensaje = "No se pudieron calcular las pruebas."
      ))
    }
    
    # Conclusión según el nivel de significancia del 5 %
    resultados$`Conclusión estadística` <- ifelse(
      resultados$Valor_p < 0.05,
      "Evidencia de asociación",
      "Sin evidencia suficiente"
    )
    
    # Presentación de resultados
    resultados$Estadistico <- round(resultados$Estadistico, 3)
    resultados$GL_numerador <- round(resultados$GL_numerador, 2)
    resultados$GL_denominador <- round(resultados$GL_denominador, 2)
    resultados$Valor_p <- ifelse(
      resultados$Valor_p < 0.001,
      "<0.001",
      formatC(resultados$Valor_p, format = "f", digits = 3)
    )
    
    resultados
    
  })
  
  # INTERPRETACIÓN DE LAS PRUEBAS DE ASOCIACIÓN
  
  output$interpretacion_pruebas <- renderUI({
    
    obtener_p <- function(formula, diseno) {
      prueba <- tryCatch(
        survey::svychisq(
          formula,
          design = diseno,
          statistic = "F"
        ),
        error = function(e) {
          message("ERROR EN INTERPRETACIÓN: ", e$message)
          NULL
        }
      )
      
      if (is.null(prueba)) return(NA_real_)
      
      as.numeric(prueba$p.value)
    }
    
    # Calcular valores p
    resultados <- list()
    
    if (!is.null(diseno_sexo)) {
      resultados[["Sexo"]] <- obtener_p(
        ~TIENE_ANEMIA_OMS + SEXO_APP,
        diseno_sexo
      )
    }
    
    if (exists("diseno_area")) {
      resultados[["Área de residencia"]] <- obtener_p(
        ~TIENE_ANEMIA_OMS + AREA_APP,
        diseno_area
      )
    }
    
    if (exists("diseno_edad")) {
      resultados[["Grupo de edad"]] <- obtener_p(
        ~TIENE_ANEMIA_OMS + GRUPO_EDAD,
        diseno_edad
      )
    }
    
    # Construir cada interpretación por separado
    interpretaciones <- lapply(names(resultados), function(nombre) {
      
      p <- resultados[[nombre]]
      
      if (is.na(p)) {
        mensaje <- "No fue posible calcular la prueba de asociación."
      } else if (p < 0.05) {
        mensaje <- paste0(
          "Existe evidencia estadística de asociación con la anemia infantil (p = ",
          format.pval(p, digits = 4),
          ")."
        )
      } else {
        mensaje <- paste0(
          "No existe evidencia estadística suficiente de asociación con la anemia infantil (p = ",
          format.pval(p, digits = 4),
          ")."
        )
      }
      
      tags$p(
        tags$strong(paste0(nombre, ": ")),
        mensaje,
        style = "margin-bottom: 12px; line-height: 1.6;"
      )
    })
    
    # Presentación vertical
    tagList(
      tags$div(
        style = "margin-top: 10px;",
        
        tags$h5(
          "Resultados de las pruebas de asociación",
          style = "color: #650D19; font-weight: 700; margin-bottom: 16px;"
        ),
        
        interpretaciones,
        
        tags$hr(),
        
        tags$p(
          tags$strong("Nivel de significancia: "),
          "5 % (α = 0.05)."
        ),
        
        tags$p(
          "Las asociaciones estadísticas no implican causalidad.",
          style = "font-style: italic; color: #626B78;"
        )
      )
    )
  })
  
# TABLA INTERACTIVA DE PREVALENCIA DEPARTAMENTAL
  
  output$tabla_geografia <- renderDT({
    
    req(!is.null(tabla_geografia))
    
    datatable(
      tabla_geografia,
      rownames = FALSE,
      extensions = "Buttons",
      options = list(
        pageLength = 25,
        dom = "Bfrtip",
        buttons = c("copy", "csv", "excel"),
        scrollX = TRUE,
        ordering = TRUE
      )
    ) %>%
      formatRound(
        columns = c("Prevalencia", "LI", "LS"),
        digits = 2
      ) %>%
      formatStyle(
        "Prevalencia",
        fontWeight = "bold",
        color = "#7B1022"
      )
    
  })
  # TABLA DE DATOS
  output$tabla_datos <- renderDT({
    
    req(!is.null(base_anemia))
    
    datatable(
      base_anemia,
      filter = "top",
      extensions = "Buttons",
      options = list(
        pageLength = 10,
        scrollX = TRUE,
        dom = "Bfrtip",
        buttons = c("copy", "csv", "excel")
      ),
      rownames = FALSE
    )
  })
  output$descargar_base_csv <- downloadHandler(
    
    filename = function() {
      "base_completa_ENDES_2025.csv"
    },
    
    content = function(file) {
      write.csv(
        base_anemia,
        file,
        row.names = FALSE,
        na = ""
      )
    }
  )
  
  
  # DESCARGAR BASE DE DATOS COMPLETA EN EXCEL
  
  output$descargar_base_excel <- downloadHandler(
    
    filename = function() {
      "base_completa_ENDES_2025.xlsx"
    },
    
    content = function(file) {
      
      if (!requireNamespace("writexl", quietly = TRUE)) {
        install.packages("writexl")
      }
      
      writexl::write_xlsx(
        base_anemia,
        path = file
      )
    }
  )
}


# 7. EJECUCIÓN -----------------------------------------------

shinyApp(ui = ui, server = server)


