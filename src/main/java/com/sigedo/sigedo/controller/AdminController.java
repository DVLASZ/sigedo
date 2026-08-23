package com.sigedo.sigedo.controller;

import com.sigedo.sigedo.model.PedidoProducto;
import com.sigedo.sigedo.service.ClienteService;
import com.sigedo.sigedo.service.EntregaService;
import com.sigedo.sigedo.service.RepartidorService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.text.NumberFormat;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

@Controller
@RequestMapping("/admin")
public class AdminController {

    @Autowired private EntregaService  entregaService;
    @Autowired private RepartidorService repartidorService;
    @Autowired private ClienteService  clienteService;
    @Autowired private JdbcTemplate    jdbc;

    /** Dashboard con contadores y resumen de repartidores. */
    @GetMapping
    public String dashboard(Model model) {
        model.addAttribute("totalClientes",      clienteService.listar().size());
        model.addAttribute("totalRepartidores",  repartidorService.listar().size());
        model.addAttribute("pendientes",         entregaService.pendientesAdmin());
        // VW_RESUMEN_REPARTIDORES — columnas en MAYUSCULAS (Oracle las devuelve asi)
        model.addAttribute("resumenRepartidores",
            jdbc.queryForList("SELECT * FROM VW_RESUMEN_REPARTIDORES"));
        return "admin/dashboard";
    }

    /**
     * Reporte A1: Historial detallado con JOIN × 5 + LISTAGG.
     * Consulta directa según FD_05 sección A1.
     */
    @GetMapping("/reportes/historial")
    public String reporteHistorial(Model model) {
        List<Map<String, Object>> historial = jdbc.queryForList("""
            SELECT
                c.nombre                                                    AS CLIENTE,
                p.id_pedido,
                p.fecha_solicitud,
                p.ped_estado,
                p.valor_total,
                LISTAGG(pr.nombre || ' x' || pp.cantidad, ', ')
                    WITHIN GROUP (ORDER BY pr.nombre)                       AS PRODUCTOS
            FROM       CLIENTE          c
            JOIN       PEDIDO           p  ON p.id_cliente  = c.id_cliente
            JOIN       PEDIDO_PRODUCTO  pp ON pp.id_pedido  = p.id_pedido
            JOIN       PRODUCTO         pr ON pr.id_producto = pp.id_producto
            GROUP BY
                c.nombre, p.id_pedido, p.fecha_solicitud,
                p.ped_estado, p.valor_total
            ORDER BY p.fecha_solicitud DESC
            """);
        model.addAttribute("historial", historial);
        // Total acumulado de todos los pedidos
        Object total = jdbc.queryForObject(
            "SELECT NVL(SUM(valor_total), 0) FROM PEDIDO", Object.class);
        model.addAttribute("totalGeneral", total);
        return "admin/reporte-historial";
    }

    /**
     * Reporte A3: Gráficos — pedidos de los últimos 7 días con suma de ingresos.
     * Toda la aritmética se hace en Java para evitar ArithmeticException en SpEL/Thymeleaf.
     */
    @GetMapping("/reportes/graficos")
    public String reporteGraficos(Model model) {
        NumberFormat nfCO = NumberFormat.getNumberInstance(new Locale("es", "CO"));
        nfCO.setMaximumFractionDigits(0);
        nfCO.setMinimumFractionDigits(0);

        try {
            DateTimeFormatter labelFmt = DateTimeFormatter.ofPattern("dd/MM/yy");

            // 1. Generar rango de 7 días en Java (hoy-6 … hoy)
            Map<String, long[]> skeleton = new LinkedHashMap<>();
            for (int i = 6; i >= 0; i--) {
                skeleton.put(LocalDate.now().minusDays(i).format(labelFmt), new long[]{0L, 0L});
            }

            // 2. Datos reales (simple GROUP BY, sin CONNECT BY)
            List<Map<String, Object>> rawData = jdbc.queryForList(
                "SELECT TO_CHAR(TRUNC(fecha_solicitud), 'DD/MM/YY') AS ETIQUETA, " +
                "       COUNT(*)                   AS NUM_PEDIDOS, " +
                "       NVL(SUM(valor_total), 0)   AS TOTAL_VENTAS " +
                "FROM   PEDIDO " +
                "WHERE  fecha_solicitud >= TRUNC(SYSDATE) - 6 " +
                "GROUP  BY TRUNC(fecha_solicitud) " +
                "ORDER  BY TRUNC(fecha_solicitud)"
            );

            // 3. Rellenar skeleton con datos reales
            for (Map<String, Object> row : rawData) {
                String lbl = String.valueOf(row.get("ETIQUETA")).trim();
                if (skeleton.containsKey(lbl)) {
                    Object np = row.get("NUM_PEDIDOS");
                    Object tv = row.get("TOTAL_VENTAS");
                    skeleton.get(lbl)[0] = np instanceof Number ? ((Number) np).longValue() : 0L;
                    skeleton.get(lbl)[1] = tv instanceof Number ? ((Number) tv).longValue() : 0L;
                }
            }

            // 4. Empaquetar para th:each
            List<Map<String, Object>> semana = new ArrayList<>();
            for (Map.Entry<String, long[]> e : skeleton.entrySet()) {
                Map<String, Object> dia = new LinkedHashMap<>();
                dia.put("ETIQUETA",     e.getKey());
                dia.put("NUM_PEDIDOS",  e.getValue()[0]);
                dia.put("TOTAL_VENTAS", e.getValue()[1]);
                semana.add(dia);
            }
            model.addAttribute("semana", semana);

            // 5. Totales de la semana — calculados en Java, pasados ya formateados
            Object rawTotal   = jdbc.queryForObject(
                "SELECT NVL(SUM(valor_total),0) FROM PEDIDO " +
                "WHERE  fecha_solicitud >= TRUNC(SYSDATE) - 6", Object.class);
            Object rawPedidos = jdbc.queryForObject(
                "SELECT COUNT(*) FROM PEDIDO " +
                "WHERE  fecha_solicitud >= TRUNC(SYSDATE) - 6", Object.class);

            BigDecimal totalSem  = rawTotal   instanceof BigDecimal ? (BigDecimal) rawTotal
                                 : rawTotal   instanceof Number     ? BigDecimal.valueOf(((Number) rawTotal).doubleValue())
                                 : BigDecimal.ZERO;
            long      pedidosSem = rawPedidos instanceof Number ? ((Number) rawPedidos).longValue() : 0L;

            // Ticket promedio — división segura con RoundingMode en Java
            String ticketPromedio = "$0";
            if (pedidosSem > 0) {
                BigDecimal avg = totalSem.divide(BigDecimal.valueOf(pedidosSem), 0, RoundingMode.HALF_UP);
                ticketPromedio = "$" + nfCO.format(avg);
            }

            model.addAttribute("pedidosSemana",   pedidosSem);
            model.addAttribute("totalSemanaFmt",  "$" + nfCO.format(totalSem));
            model.addAttribute("ticketPromedio",  ticketPromedio);

            // 6. Top 5 productos (gráfico de dona)
            List<Map<String, Object>> topProductos = jdbc.queryForList(
                "SELECT pr.nombre AS NOMBRE, SUM(pp.cantidad) AS TOTAL_VENDIDO " +
                "FROM   PRODUCTO pr JOIN PEDIDO_PRODUCTO pp ON pp.id_producto = pr.id_producto " +
                "GROUP  BY pr.nombre ORDER BY TOTAL_VENDIDO DESC FETCH FIRST 5 ROWS ONLY"
            );
            model.addAttribute("topProductos", topProductos);

        } catch (Exception ex) {
            model.addAttribute("semana",         List.of());
            model.addAttribute("topProductos",   List.of());
            model.addAttribute("pedidosSemana",  0L);
            model.addAttribute("totalSemanaFmt", "$0");
            model.addAttribute("ticketPromedio", "$0");
            model.addAttribute("errorGraficos",  "No se pudo cargar la informacion: " + ex.getMessage());
        }

        return "admin/reporte-graficos";
    }

    /**
     * Reporte A2: Productos más populares.
     * Usa SUM() OVER() como window function para calcular % de popularidad
     * relativo al total de unidades vendidas entre el top-10.
     * Cada producto muestra su cuota real de ventas — no se repite 100% en empates.
     */
    @GetMapping("/reportes/populares")
    public String reportePopulares(Model model) {
        List<Map<String, Object>> populares = jdbc.queryForList("""
            SELECT nombre,
                   TOTAL_VENDIDO,
                   EN_PEDIDOS,
                   ROUND(100.0 * TOTAL_VENDIDO / SUM(TOTAL_VENDIDO) OVER (), 1) AS PCT_POPULARIDAD
            FROM (
                SELECT pr.nombre,
                       SUM(pp.cantidad)             AS TOTAL_VENDIDO,
                       COUNT(DISTINCT pp.id_pedido) AS EN_PEDIDOS
                FROM  PRODUCTO        pr
                JOIN  PEDIDO_PRODUCTO pp ON pp.id_producto = pr.id_producto
                GROUP BY pr.nombre
                HAVING SUM(pp.cantidad) > 0
                ORDER BY TOTAL_VENDIDO DESC
                FETCH FIRST 10 ROWS ONLY
            )
            ORDER BY TOTAL_VENDIDO DESC
            """);
        model.addAttribute("populares", populares);
        return "admin/reporte-populares";
    }

    /**
     * Detalle completo de un pedido para admin:
     * estado, cliente, pago, repartidor, dirección y líneas de producto.
     * Usa VW_PEDIDOS_COMPLETO (ya tiene todos los JOINs) + consulta de productos.
     */
    @GetMapping("/pedidos/{id}")
    public String detallePedido(@PathVariable Long id, Model model) {
        // Cabecera + pago + entrega + repartidor + dirección (vista)
        List<Map<String, Object>> rows = jdbc.queryForList(
            "SELECT * FROM VW_PEDIDOS_COMPLETO WHERE id_pedido = ?", id
        );
        if (rows.isEmpty()) return "redirect:/admin/entregas";
        model.addAttribute("pedido", rows.get(0));

        // Líneas de productos
        List<PedidoProducto> productos = jdbc.query(
            "SELECT PP.id_pedido, PP.id_producto, PR.nombre AS nombre_producto, " +
            "       PP.cantidad, PP.precio_captura " +
            "FROM PEDIDO_PRODUCTO PP " +
            "JOIN PRODUCTO PR ON PR.id_producto = PP.id_producto " +
            "WHERE PP.id_pedido = ? ORDER BY PR.nombre",
            (rs, rowNum) -> {
                PedidoProducto pp = new PedidoProducto();
                pp.setNombreProducto(rs.getString("nombre_producto"));
                pp.setCantidad(rs.getInt("cantidad"));
                pp.setPrecioCaptura(rs.getBigDecimal("precio_captura"));
                return pp;
            }, id
        );
        model.addAttribute("productos", productos);
        return "admin/pedido-detalle";
    }
}
