package com.sigedo.sigedo.controller;

import com.sigedo.sigedo.model.Cuenta;
import com.sigedo.sigedo.model.dto.PagoForm;
import com.sigedo.sigedo.service.EntregaService;
import com.sigedo.sigedo.service.PedidoService;
import com.sigedo.sigedo.service.ProductoService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;
import jakarta.validation.Valid;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.dao.DataAccessException;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.validation.BindingResult;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

@Controller
@RequestMapping("/pedidos")
public class PedidoController {

    @Autowired
    private PedidoService pedidoService;

    @Autowired
    private ProductoService productoService;

    @Autowired
    private EntregaService entregaService;

    /** Formulario: seleccionar productos del catalogo. */
    @GetMapping("/nuevo")
    public String formNuevo(Model model) {
        model.addAttribute("catalogo", productoService.catalogo());
        return "pedido/nuevo";
    }

    /**
     * Crea el pedido con los productos seleccionados.
     * El formulario envía arrays paralelos: idProducto[] y cantidad[].
     * Se filtran los ítems con cantidad <= 0.
     */
    @PostMapping
    public String crear(HttpServletRequest request,
                        HttpSession session,
                        Model model) {

        String[] idsParam   = request.getParameterValues("idProducto");
        String[] cantsParam = request.getParameterValues("cantidad");

        // Construir listas filtrando cantidad = 0
        List<Long>    ids   = new ArrayList<>();
        List<Integer> cants = new ArrayList<>();

        if (idsParam != null) {
            for (int i = 1; i < idsParam.length; i++) {
                try {
                    int c = Integer.parseInt(cantsParam[i].trim());
                    if (c > 0) {
                        ids.add(Long.parseLong(idsParam[i]));
                        cants.add(c);
                    }
                } catch (NumberFormatException ignored) {}
            }
        }

        if (ids.isEmpty()) {
            model.addAttribute("error", "Debes seleccionar al menos un producto con cantidad mayor a 0.");
            model.addAttribute("catalogo", productoService.catalogo());
            return "pedido/nuevo";
        }

        Cuenta usuario = (Cuenta) session.getAttribute("usuario");
        try {
            long idPedido = pedidoService.crearPedido(usuario.getIdCliente(), ids, cants);
            return "redirect:/pedidos/" + idPedido;
        } catch (DataAccessException ex) {
            String mensaje = "Error al crear el pedido.";
            if (ex.getCause() instanceof SQLException sql) {
                mensaje = switch (sql.getErrorCode()) {
                    case 20202 -> "Stock insuficiente para uno de los productos seleccionados.";
                    case 20203 -> "Uno de los productos no existe o no esta disponible.";
                    case 20303 -> "Tu cuenta de cliente no esta activa.";
                    case 20304 -> "El pedido no esta en estado RECIBIDO.";
                    default    -> "Error Oracle " + sql.getErrorCode() + ": " + sql.getMessage();
                };
            }
            model.addAttribute("error", mensaje);
            model.addAttribute("catalogo", productoService.catalogo());
            return "pedido/nuevo";
        }
    }

    @GetMapping("/{id}")
    public String detalle(@PathVariable Long id, Model model) {
        model.addAttribute("pedido", pedidoService.detalle(id));
        // Datos de entrega (repartidor, dirección) — null si aún no fue asignado
        try {
            model.addAttribute("entrega", entregaService.entregaPorPedido(id));
        } catch (Exception ex) {
            model.addAttribute("entrega", null);
        }
        return "pedido/detalle";
    }

    @GetMapping("/historial")
    public String historial(HttpSession session, Model model) {
        Cuenta usuario = (Cuenta) session.getAttribute("usuario");
        model.addAttribute("pedidos", pedidoService.historialCliente(usuario.getIdCliente()));
        return "pedido/historial";
    }

    // ── PAGO DEL CLIENTE ──────────────────────────────────────────────────────

    /** Formulario para que el cliente registre el pago de un pedido RECIBIDO. */
    @GetMapping("/{id}/pago")
    public String formPago(@PathVariable Long id, Model model) {
        PagoForm form = new PagoForm();
        form.setIdPedido(id);
        model.addAttribute("pagoForm", form);
        model.addAttribute("idPedido", id);
        return "pedido/pago-form";
    }

    /** Registra el pago del cliente y lo confirma automaticamente. */
    @PostMapping("/{id}/pago")
    public String registrarPago(@PathVariable Long id,
                                @Valid @ModelAttribute PagoForm form,
                                BindingResult errors,
                                Model model,
                                RedirectAttributes ra) {
        form.setIdPedido(id);  // asegurar que coincide con la URL
        if (errors.hasErrors()) {
            model.addAttribute("idPedido", id);
            return "pedido/pago-form";
        }
        try {
            entregaService.registrarPago(form);
            ra.addFlashAttribute("ok",
                "✓ Pago registrado y confirmado. El administrador asignará un repartidor pronto.");
            return "redirect:/pedidos/historial";
        } catch (IllegalArgumentException ex) {
            // Monto insuficiente u otro error de negocio: volver al formulario con el mensaje
            model.addAttribute("idPedido", id);
            model.addAttribute("error", ex.getMessage());
            return "pedido/pago-form";
        } catch (DataAccessException ex) {
            String msg = "Error al registrar el pago.";
            if (ex.getCause() instanceof SQLException sql) {
                msg = switch (sql.getErrorCode()) {
                    case 20503 -> "El pedido no existe.";
                    case 20504 -> "Este pedido ya tiene un pago registrado.";
                    case 20505 -> "El monto debe ser mayor que cero.";
                    default    -> "Error Oracle " + sql.getErrorCode() + ": " + sql.getMessage();
                };
            }
            model.addAttribute("idPedido", id);
            model.addAttribute("error", msg);
            return "pedido/pago-form";
        }
    }
}
