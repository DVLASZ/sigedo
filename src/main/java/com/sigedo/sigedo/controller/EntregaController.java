package com.sigedo.sigedo.controller;

import com.sigedo.sigedo.model.Cuenta;
import com.sigedo.sigedo.model.dto.EntregaAsignacionForm;
import com.sigedo.sigedo.model.dto.PagoForm;
import com.sigedo.sigedo.service.EntregaService;
import com.sigedo.sigedo.service.PedidoService;
import com.sigedo.sigedo.service.RepartidorService;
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

@Controller
public class EntregaController {

    @Autowired private EntregaService    entregaService;
    @Autowired private PedidoService     pedidoService;
    @Autowired private RepartidorService repartidorService;

    // ── MIS ENTREGAS (repartidor) ──────────────────────────────────────────────

    @GetMapping("/repartidor/mis-entregas")
    public String misEntregas(HttpSession session, Model model) {
        Cuenta usuario = (Cuenta) session.getAttribute("usuario");
        model.addAttribute("entregas", entregaService.misEntregas(usuario.getIdRepartidor()));
        return "repartidor/mis-entregas";
    }

    @PostMapping("/repartidor/entregas/{id}/entregar")
    public String marcarEntregado(@PathVariable Long id, RedirectAttributes ra) {
        try {
            entregaService.marcarEntregado(id);
            ra.addFlashAttribute("ok", "Entrega marcada como completada.");
        } catch (DataAccessException ex) {
            String msg = "Error al marcar entrega.";
            if (ex.getCause() instanceof SQLException sql) {
                msg = switch (sql.getErrorCode()) {
                    case 20501 -> "El pago aun no ha sido confirmado por el administrador.";
                    case 20510 -> "Solo se puede marcar ENTREGADO una entrega EN_CAMINO.";
                    case 20511 -> "La entrega no existe o no tiene pago registrado.";
                    default    -> "Error Oracle " + sql.getErrorCode() + ": " + sql.getMessage();
                };
            }
            ra.addFlashAttribute("error", msg);
        }
        return "redirect:/repartidor/mis-entregas";
    }

    @PostMapping("/repartidor/entregas/{id}/fallido")
    public String marcarFallido(@PathVariable Long id,
                                @RequestParam(defaultValue = "") String observacion,
                                RedirectAttributes ra) {
        try {
            entregaService.marcarFallido(id, observacion);
            ra.addFlashAttribute("ok", "Entrega marcada como no realizada.");
        } catch (Exception ex) {
            ra.addFlashAttribute("error", "Error al registrar fallo: " + ex.getMessage());
        }
        return "redirect:/repartidor/mis-entregas";
    }

    // ── ADMIN: GESTIÓN DE ENTREGAS ─────────────────────────────────────────────

    /**
     * Vista principal de entregas — muestra dos tablas:
     * 1. Pedidos RECIBIDOS pendientes (para registrar/confirmar pago y asignar)
     * 2. Historial de ENTREGA ya asignadas
     */
    @GetMapping("/admin/entregas")
    public String listarTodas(Model model) {
        try {
            model.addAttribute("pendientes", entregaService.pendientesAdmin());
        } catch (Exception ex) {
            model.addAttribute("pendientes", java.util.Collections.emptyList());
            model.addAttribute("error", "Error al cargar pedidos pendientes: " + ex.getMessage());
        }
        try {
            model.addAttribute("entregas", entregaService.listarTodas());
        } catch (Exception ex) {
            model.addAttribute("entregas", java.util.Collections.emptyList());
            model.addAttribute("error", "Error al cargar historial de entregas: " + ex.getMessage());
        }
        return "admin/entregas";
    }

    // ── ADMIN: ASIGNAR REPARTIDOR ──────────────────────────────────────────────

    @GetMapping("/admin/entregas/asignar")
    public String formAsignar(@RequestParam(required = false) Long idPedido, Model model) {
        if (idPedido != null) model.addAttribute("preselectedPedido", idPedido);
        recargarFormAsignar(model);
        return "admin/entrega-asignar";
    }

    /** Recarga los datos del formulario de asignación con manejo seguro de errores. */
    private void recargarFormAsignar(Model model) {
        try { model.addAttribute("pedidosPendientes", pedidoService.listarRecibidos()); }
        catch (Exception e) { model.addAttribute("pedidosPendientes", java.util.Collections.emptyList()); }
        try { model.addAttribute("repartidores", repartidorService.disponibles()); }
        catch (Exception e) { model.addAttribute("repartidores", java.util.Collections.emptyList()); }
        if (!model.containsAttribute("asignacionForm")) {
            model.addAttribute("asignacionForm", new EntregaAsignacionForm());
        }
    }

    @PostMapping("/admin/entregas/asignar")
    public String asignar(@Valid @ModelAttribute EntregaAsignacionForm form,
                          BindingResult errors, Model model, RedirectAttributes ra) {
        if (errors.hasErrors()) {
            recargarFormAsignar(model);
            return "admin/entrega-asignar";
        }
        try {
            entregaService.asignarRepartidor(form);
            ra.addFlashAttribute("ok", "Repartidor asignado. El pedido pasa a EN_CAMINO.");
            return "redirect:/admin/entregas";
        } catch (IllegalArgumentException ex) {
            // Validaciones de negocio (pago no confirmado, direccion de otro cliente, etc.)
            model.addAttribute("error", ex.getMessage());
            recargarFormAsignar(model);
            model.addAttribute("preselectedPedido", form.getIdPedido());
            return "admin/entrega-asignar";
        } catch (DataAccessException ex) {
            String msg = "Error al asignar.";
            if (ex.getCause() instanceof SQLException sql) {
                msg = switch (sql.getErrorCode()) {
                    case 20501 -> "El pago del pedido aun no esta CONFIRMADO. Confirma el pago primero.";
                    case 20502 -> "El repartidor seleccionado no esta disponible.";
                    case 20508 -> "El pedido no esta en estado RECIBIDO.";
                    case 20509 -> "El pedido no tiene pago registrado. Registra y confirma el pago primero.";
                    default    -> "Error Oracle " + sql.getErrorCode() + ": " + sql.getMessage();
                };
            }
            model.addAttribute("error", msg);
            recargarFormAsignar(model);
            model.addAttribute("preselectedPedido", form.getIdPedido());
            return "admin/entrega-asignar";
        }
    }

    // ── PAGOS ──────────────────────────────────────────────────────────────────

    @GetMapping("/admin/pagos/nuevo")
    public String formPago(@RequestParam(required = false) Long idPedido, Model model) {
        PagoForm form = new PagoForm();
        if (idPedido != null) form.setIdPedido(idPedido);
        model.addAttribute("pagoForm", form);
        return "admin/pago-form";
    }

    @PostMapping("/admin/pagos")
    public String registrarPago(@Valid @ModelAttribute PagoForm form,
                                BindingResult errors, Model model, RedirectAttributes ra) {
        if (errors.hasErrors()) return "admin/pago-form";
        try {
            entregaService.registrarPago(form);
            ra.addFlashAttribute("ok", "Pago registrado (PENDIENTE). Confirma el pago para poder asignar repartidor.");
            return "redirect:/admin/entregas";
        } catch (DataAccessException ex) {
            String msg = "Error al registrar pago.";
            if (ex.getCause() instanceof SQLException sql) {
                msg = switch (sql.getErrorCode()) {
                    case 20503 -> "El pedido indicado no existe.";
                    case 20504 -> "El pedido ya tiene un pago registrado.";
                    case 20505 -> "El monto debe ser mayor que cero.";
                    default    -> "Error Oracle " + sql.getErrorCode() + ": " + sql.getMessage();
                };
            }
            model.addAttribute("error", msg);
            model.addAttribute("pagoForm", form);
            return "admin/pago-form";
        }
    }

    /** Confirma el pago (PENDIENTE → PAGADO). Recibe id_pedido, busca id_pago internamente. */
    @PostMapping("/admin/pagos/{idPedido}/confirmar")
    public String confirmarPago(@PathVariable Long idPedido, RedirectAttributes ra) {
        try {
            entregaService.confirmarPago(idPedido);
            ra.addFlashAttribute("ok", "Pago CONFIRMADO. Ya puedes asignar un repartidor.");
        } catch (IllegalArgumentException ex) {
            ra.addFlashAttribute("error", ex.getMessage());
        } catch (DataAccessException ex) {
            String msg = "Error al confirmar pago.";
            if (ex.getCause() instanceof SQLException sql) {
                msg = switch (sql.getErrorCode()) {
                    case 20506 -> "El pago ya estaba confirmado.";
                    case 20507 -> "El pago no existe.";
                    default    -> "Error Oracle " + sql.getErrorCode() + ": " + sql.getMessage();
                };
            }
            ra.addFlashAttribute("error", msg);
        }
        return "redirect:/admin/entregas";
    }
}
