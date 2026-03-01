# exponential_growth_app.R
# Exponential Growth Visualizer with Rule of 70
# Requires: shiny, ggplot2, scales, writexl
# Run with: shiny::runApp("exponential_growth_app.R")

library(shiny)
library(ggplot2)
library(scales)
library(writexl)

# ── UI ────────────────────────────────────────────────────────────────────────

ui <- shiny::fluidPage(

  shiny::titlePanel("Exponential Growth & Rule of 70"),

  shiny::sidebarLayout(

    shiny::sidebarPanel(
      width = 3,

      shiny::numericInput(
        inputId = "start_val",
        label   = "Starting Value",
        value   = 1000,
        min     = 1,
        step    = 100
      ),

      shiny::numericInput(
        inputId = "rate",
        label   = "Growth Rate (%)",
        value   = 5,
        min     = 0.1,
        max     = 50,
        step    = 0.5
      ),

      shiny::numericInput(
        inputId = "years",
        label   = "Time Horizon (years)",
        value   = 15,
        min     = 5,
        max     = 200,
        step    = 5
      ),

      shiny::hr(),

      shiny::helpText(
        shiny::strong("Plot shows three curves:"),
        shiny::br(),
        "\u00bd\u00d7, 1\u00d7, and 2\u00d7 your entered rate.",
        shiny::br(), shiny::br(),
        "Dashed lines mark the 2\u00d7 and 3\u00d7 thresholds of the starting value."
      ),

      shiny::hr(),

      shiny::h5(shiny::strong("Downloads")),
      shiny::downloadButton("dl_plot",  "Plot (.png)"),
      shiny::br(), shiny::br(),
      shiny::downloadButton("dl_table", "Table (.xlsx)"),
      shiny::br(), shiny::br(),
      shiny::downloadButton("dl_table_png", "Table (.png)")
    ),

    shiny::mainPanel(
      width = 9,
      shiny::plotOutput("growth_plot", height = "430px"),
      shiny::hr(),
      shiny::h4("Time to Double: Rule of 70 at Various Growth Rates"),
      shiny::helpText(
        "Rule of 70 approximation: Time to Double \u2248 70 / rate.  ",
        "Exact Time to Double: ln(2) / ln(1 + r).  ",
        "Your entered rate is highlighted in yellow."
      ),
      shiny::uiOutput("doubling_table_ui")
    )
  )
)

# ── Helpers ───────────────────────────────────────────────────────────────────

make_growth_data <- function(start_val, rate_pct, years) {
  t_seq  <- seq(0, years, by = 1)
  rates  <- pmax(c(rate_pct / 2, rate_pct, rate_pct * 2), 0.1)
  labels <- paste0(rates, "%")

  do.call(rbind, lapply(seq_along(rates), function(i) {
    data.frame(
      year  = t_seq,
      value = start_val * (1 + rates[i] / 100)^t_seq,
      rate  = factor(labels[i], levels = labels),
      stringsAsFactors = FALSE
    )
  }))
}

make_doubling_table <- function(rate_pct) {
  step <- ifelse(rate_pct <= 2,  0.25,
          ifelse(rate_pct <= 5,  0.5,
          ifelse(rate_pct <= 15, 1, 2)))
  lower <- pmax(0.1, rate_pct / 2)
  upper <- rate_pct * 2
  rates <- unique(sort(c(seq(lower, upper, by = step), rate_pct)))
  rates <- round(rates, 4)

  data.frame(
    `Growth Rate (%)`                      = rates,
    `Time to Double: Rule of 70 (yrs)`    = round(70  / rates, 2),
    `Time to Double: Exact (yrs)`          = round(log(2) / log(1 + rates / 100), 2),
    check.names                            = FALSE
  )
}

make_plot <- function(df, start_val, rate_pct, years) {
  two_x   <- start_val * 2
  three_x <- start_val * 3
  y_max   <- max(df$value, three_x) * 1.06

  ggplot2::ggplot(df, ggplot2::aes(x = year, y = value, colour = rate)) +

    ggplot2::geom_hline(yintercept = two_x,   linetype = "dashed",
                        colour = "#555555", linewidth = 0.75) +
    ggplot2::geom_hline(yintercept = three_x, linetype = "dashed",
                        colour = "#555555", linewidth = 0.75) +

    ggplot2::annotate("text", x = years * 0.01, y = two_x   * 1.03,
                      label = paste0("2\u00d7  (", scales::comma(two_x,   accuracy = 1), ")"),
                      hjust = 0, colour = "#444444", size = 4.5) +
    ggplot2::annotate("text", x = years * 0.01, y = three_x * 1.03,
                      label = paste0("3\u00d7  (", scales::comma(three_x, accuracy = 1), ")"),
                      hjust = 0, colour = "#444444", size = 4.5) +

    ggplot2::geom_line(linewidth = 1.9) +

    ggplot2::scale_colour_manual(
      values = setNames(c("#2196F3", "#E53935", "#43A047"), levels(df$rate)),
      name   = "Annual\nGrowth Rate"
    ) +

    ggplot2::scale_y_continuous(
      labels = scales::comma_format(accuracy = 1),
      limits = c(NA, y_max),
      expand = ggplot2::expansion(mult = c(0.02, 0.04))
    ) +

    ggplot2::scale_x_continuous(breaks = scales::pretty_breaks(n = 10)) +

    ggplot2::labs(
      title    = paste0("Exponential Growth Over ", years, " Years"),
      subtitle = paste0(
        "Starting value = ", scales::comma(start_val, accuracy = 1),
        "   \u2022   Entered rate = ", rate_pct, "%",
        "   \u2022   Also shown at \u00bd\u00d7 and 2\u00d7 the entered rate"
      ),
      x = "Year",
      y = "Value"
    ) +

    ggplot2::theme_bw(base_size = 16) +
    ggplot2::theme(
      legend.position  = "right",
      legend.text      = ggplot2::element_text(size = 14),
      legend.title     = ggplot2::element_text(size = 14),
      plot.title       = ggplot2::element_text(face = "bold"),
      plot.subtitle    = ggplot2::element_text(colour = "grey40", size = 13),
      axis.text        = ggplot2::element_text(size = 13),
      axis.title       = ggplot2::element_text(size = 14),
      panel.grid.minor = ggplot2::element_blank()
    )
}

# ── Server ────────────────────────────────────────────────────────────────────

server <- function(input, output, session) {

  growth_df <- shiny::reactive({
    shiny::req(input$start_val, input$rate, input$years)
    make_growth_data(input$start_val, input$rate, input$years)
  })

  doubling_df <- shiny::reactive({
    shiny::req(input$rate)
    make_doubling_table(input$rate)
  })

  output$growth_plot <- shiny::renderPlot({
    make_plot(growth_df(), input$start_val, input$rate, input$years)
  })

  output$doubling_table_ui <- shiny::renderUI({
    df      <- doubling_df()
    entered <- round(input$rate, 4)

    rows <- lapply(seq_len(nrow(df)), function(i) {
      rval     <- df[i, 1]
      is_match <- isTRUE(all.equal(rval, entered))
      bg       <- if (is_match) "#FFF9C4" else if (i %% 2 == 0) "#F5F5F5" else "#FFFFFF"
      fw       <- if (is_match) "bold"    else "normal"

      shiny::tags$tr(
        style = paste0("background-color:", bg, "; font-weight:", fw, ";"),
        shiny::tags$td(style = "padding:5px 14px; text-align:right;",
                       formatC(df[i, 1], format = "f", digits = 2)),
        shiny::tags$td(style = "padding:5px 14px; text-align:right;",
                       formatC(df[i, 2], format = "f", digits = 2)),
        shiny::tags$td(style = "padding:5px 14px; text-align:right;",
                       formatC(df[i, 3], format = "f", digits = 2))
      )
    })

    header <- shiny::tags$tr(
      style = "background-color:#1565C0; color:white; font-weight:bold;",
      shiny::tags$th(style = "padding:6px 14px; text-align:right;", "Growth Rate (%)"),
      shiny::tags$th(style = "padding:6px 14px; text-align:right;", "Time to Double: Rule of 70 (yrs)"),
      shiny::tags$th(style = "padding:6px 14px; text-align:right;", "Time to Double: Exact (yrs)")
    )

    shiny::tags$table(
      style = "border-collapse:collapse; width:55%; border:1px solid #CCCCCC; font-size:14px;",
      shiny::tags$thead(header),
      shiny::tags$tbody(rows)
    )
  })

  output$dl_plot <- shiny::downloadHandler(
    filename = function() paste0("exp_growth_", input$rate, "pct.png"),
    content  = function(file) {
      p <- make_plot(growth_df(), input$start_val, input$rate, input$years)
      ggplot2::ggsave(file, plot = p, width = 10, height = 6, dpi = 150, bg = "white")
    }
  )

  output$dl_table <- shiny::downloadHandler(
    filename = function() paste0("rule_of_70_", input$rate, "pct.xlsx"),
    content  = function(file) writexl::write_xlsx(doubling_df(), path = file)
  )

  # Helper: render the doubling table as a ggplot for PNG export
  make_table_plot <- function(df, entered_rate) {
    col_names <- c("Growth Rate (%)",
                   "Time to Double:\nRule of 70 (yrs)",
                   "Time to Double:\nExact (yrs)")
    n_rows    <- nrow(df)
    n_cols    <- length(col_names)

    # Long format for cells
    cells <- do.call(rbind, lapply(seq_len(n_rows), function(i) {
      data.frame(
        row     = i,
        col     = 1:n_cols,
        label   = c(formatC(df[i, 1], format = "f", digits = 2),
                    formatC(df[i, 2], format = "f", digits = 2),
                    formatC(df[i, 3], format = "f", digits = 2)),
        is_match = isTRUE(all.equal(df[i, 1], round(entered_rate, 4))),
        stringsAsFactors = FALSE
      )
    }))
    cells$bg <- ifelse(cells$is_match, "#FFF9C4",
                  ifelse(cells$row %% 2 == 0, "#F0F0F0", "#FFFFFF"))
    cells$fw <- ifelse(cells$is_match, "bold", "plain")

    # Header row
    header <- data.frame(
      row   = 0,
      col   = 1:n_cols,
      label = col_names,
      bg    = "#1565C0",
      fw    = "bold",
      is_match = FALSE,
      stringsAsFactors = FALSE
    )

    all_cells <- rbind(header, cells)
    all_cells$text_col <- ifelse(all_cells$row == 0, "white", "black")

    ggplot2::ggplot(all_cells,
                    ggplot2::aes(x = col, y = -(row))) +
      ggplot2::geom_tile(ggplot2::aes(fill = bg), colour = "#CCCCCC",
                         linewidth = 0.4) +
      ggplot2::geom_text(ggplot2::aes(label = label, fontface = fw,
                                       colour = text_col),
                         size = 4.2, hjust = 0.5) +
      ggplot2::scale_fill_identity() +
      ggplot2::scale_colour_identity() +
      ggplot2::scale_x_continuous(
        breaks = 1:n_cols,
        labels = col_names,
        position = "top"
      ) +
      ggplot2::theme_void(base_size = 13) +
      ggplot2::theme(
        axis.text.x.top  = ggplot2::element_blank(),
        axis.text.y      = ggplot2::element_blank(),
        plot.margin      = ggplot2::margin(10, 10, 10, 10)
      ) +
      ggplot2::labs(title = paste0("Time to Double \u2014 Growth Rate: ",
                                    entered_rate, "%"),
                    caption = "Yellow row = entered rate.  Rule of 70: Time to Double \u2248 70 / rate.") +
      ggplot2::theme(
        plot.title   = ggplot2::element_text(face = "bold", size = 14,
                                              hjust = 0.5, margin = ggplot2::margin(b = 6)),
        plot.caption = ggplot2::element_text(size = 10, colour = "grey50",
                                              hjust = 0.5, margin = ggplot2::margin(t = 6))
      )
  }

  output$dl_table_png <- shiny::downloadHandler(
    filename = function() paste0("rule_of_70_", input$rate, "pct.png"),
    content  = function(file) {
      df <- doubling_df()
      p  <- make_table_plot(df, input$rate)
      n  <- nrow(df)
      ggplot2::ggsave(file, plot = p,
                      width = 6, height = 0.42 * (n + 1) + 1.2,
                      dpi = 150, bg = "white")
    }
  )
}

# ── Launch ────────────────────────────────────────────────────────────────────

shiny::shinyApp(ui = ui, server = server)
