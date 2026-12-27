##~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
##                Función para armar una base de tuits de cero              ----
##~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
# Versión simplificada - Sin OpenAI
# Los tips se generan con /agregar-tip y se guardan en la hoja "Produccion"

##~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
##              Elimina URLs duplicadas del contenido generado por LLM      ----
##~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
remove_duplicate_links <- function(texto, url) {
  url_escaped <- gsub("([.?+*^${}()|\\[\\]\\\\])", "\\\\\\1", url)
  lineas <- strsplit(texto, "\n")[[1]]
  lineas_limpias <- lineas[!grepl(url_escaped, lineas)]
  texto_limpio <- paste(lineas_limpias, collapse = "\n")
  gsub("\\s+$", "", texto_limpio)
}

crear_base_historica <- function(){

  # Link a la hoja de cálculo
  url <- "https://docs.google.com/spreadsheets/d/1OKGyVgAy1YhKfaGP_p0rwXWdVnQfovFRsgzo5qRQ3eo/edit#gid=0"

  # Habilito acceso público
  googlesheets4::gs4_deauth()

  # Leo hoja de cálculo
  base_r_tips <- googlesheets4::read_sheet(url,
                                           sheet = "Produccion")

  ### Las que se repitieron muchas veces
  tip1 <- base_r_tips |>
    dplyr::filter(
      stringr::str_detect(
        tip,
        "clean|numeric_to|Gente Sociable|pointblank|ARTofR|madre|read_sheet|Quarto|coalesce|of Us|Metropolitana"))

  base_r_tips <- base_r_tips |>
    dplyr::bind_rows(tip1)

  conteo_tuits <- base_r_tips |>
    dplyr::group_by(tip) |>
    dplyr::summarise(cant_tuits = dplyr::n()) |>
    dplyr::ungroup()

  base_r_tips <- base_r_tips |>
    dplyr::left_join(conteo_tuits)

  if(file.exists("data/r_tips_historial.rds")){

    file.remove("data/r_tips_historial.rds")

    saveRDS(base_r_tips, "data/r_tips_historial.rds")

  } else {

    saveRDS(base_r_tips, "data/r_tips_historial.rds")
  }
}

##~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
##                  Función para Seleccionar un tuit al azar                ----
##~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~

seleccionar_tuit <- function(base){
  ### Saco al azar uno de esos tuits
  ### (excluye filas malformadas del historial: tema/tip NA — issue #8)
  base_tuit <- base |>
    dplyr::filter(!is.na(tema), !is.na(tip)) |>
    dplyr::slice_min(order_by = cant_tuits, n = 2) |>
    dplyr::select(-cant_tuits) |>
    dplyr::sample_n(1)

  return(base_tuit)
}



##~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
##                    Función para armar el tuit a publicar                 ----
##~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
### Armado de tuit - Versión simple (sin IA)
### Lee el tip ya escrito de la columna "tip" en Google Sheets

armar_tuit <- function(base){

  tema <- base$tema
  tip <- base$tip
  autor <- base$autor
  web <- base$web

  # Guard: una fila con tema/tip NA no puede armar un tuit (issue #8).
  # Fallar acá a propósito: mejor un run rojo y visible que postear "[NA] - NA".
  if (is.na(tema) || is.na(tip)) {
    stop("armar_tuit(): la fila seleccionada tiene tema/tip NA — no se puede armar el tuit")
  }

  ### unicode source: https://unicode.org/emoji/charts/full-emoji-list.html
  funcion <- "\U0001F6E0"
  recursos <- "\U0001f4da"
  paquete <- "\U0001f4e6"
  referentes <- "\U0001f5e3"
  mapas <- "\U0001f5fa"
  bot <- "\U0001F916"
  shiny <- "\U0001F5A5"
  referente <- "\U0001F9D1 \U0001F468 "
  tidyverse <- "\U0001F9F9"
  articulo <- "\U0001F4F0"

  # Asignar emoji según tema
  if(tema == "funcion"){
    tema <- glue::glue("{toupper(tema)} {funcion}")
  }

  if(tema == "paquete"){
    tema <- glue::glue("{toupper(tema)} {paquete}")
  }

  if(tema == "recurso"){
    tema <- glue::glue("{toupper(tema)} {recursos}")
  }

  if(tema == "referente"){
    tema <- glue::glue("{toupper(tema)} {referentes}")
  }

  if(tema == "bot"){
    tema <- glue::glue("{toupper(tema)} {bot}")
  }

  if(tema == "mapas"){
    tema <- glue::glue("{toupper(tema)} {mapas}")
  }

  if(tema == "shiny"){
    tema <- glue::glue("{toupper(tema)} {shiny}")
  }

  if(tema == "tidyverse"){
    tema <- glue::glue("{toupper(tema)} {tidyverse}")
  }

  if(tema == "artículo"){
    tema <- glue::glue("{toupper(tema)} {articulo}")
  }

  hashtag_maxima <- "#RStats #RStatsES #Rtips #DataScience"

  # Tips generados por el bot de ingesta ya traen encabezado "[Tip de R - ...]"
  # y tienen URL, autor y hashtags embebidos: publicar tal cual, sin wrapping.
  if (grepl("^\\[Tip de R", trimws(tip))) {
    return(trimws(tip))
  }

  ### Estructura legacy del tuit (tips anteriores al bot de ingesta)
  ## [TEMA] - tip
  ## web
  ## autor
  ## hashtags

  tuit_tema_tip <- glue::glue("[{tema}] - {tip}")

  ### Si hay web
  if(!is.null(web) && !is.na(web)){
    tuit_tema_tip_web <- glue::glue("{tuit_tema_tip} \n \n\U0001F310 {web}")
  } else {
    tuit_tema_tip_web <- glue::glue("{tuit_tema_tip}")
  }

  ### Si hay autor/a
  if(!is.na(autor)){
    tuit_tema_tip_web_autor <- glue::glue("{tuit_tema_tip_web}\n\U270D\U0001F3FC {autor} \n \n{hashtag_maxima}")
  } else {
    tuit_tema_tip_web_autor <- glue::glue("{tuit_tema_tip_web} \n \n{hashtag_maxima}")
  }

  return(tuit_tema_tip_web_autor)
}
