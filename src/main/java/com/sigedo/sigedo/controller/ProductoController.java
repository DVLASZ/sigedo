package com.sigedo.sigedo.controller;

import com.sigedo.sigedo.model.Producto;
import com.sigedo.sigedo.model.dto.ProductoForm;
import com.sigedo.sigedo.service.ProductoService;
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
@RequestMapping("/admin/productos")
public class ProductoController {

    @Autowired
    private ProductoService productoService;

    /** Lista TODOS los productos (activos e inactivos) — vista admin con stock y estado. */
    @GetMapping
    public String listar(Model model) {
        model.addAttribute("productos", productoService.listarAdmin());
        return "admin/productos";
    }

    @GetMapping("/nuevo")
    public String formNuevo(Model model) {
        model.addAttribute("productoForm", new ProductoForm());
        return "admin/producto-form";
    }

    @PostMapping
    public String crear(@Valid @ModelAttribute ProductoForm form,
                        BindingResult errors, Model model) {
        if (errors.hasErrors()) return "admin/producto-form";
        try {
            productoService.crear(form);
            return "redirect:/admin/productos?ok";
        } catch (DataAccessException ex) {
            String msg = "Error al crear el producto.";
            if (ex.getCause() instanceof SQLException sql) {
                msg = "Error Oracle " + sql.getErrorCode() + ": " + sql.getMessage();
            } else if (ex.getMessage() != null) {
                msg = ex.getMessage();
            }
            model.addAttribute("error", msg);
            return "admin/producto-form";
        }
    }

    /**
     * Carga el formulario de edición pre-rellenado con los datos actuales del producto.
     * Usa productoService.buscarPorId() y convierte al ProductoForm para que
     * th:field=* funcione correctamente (th:field toma precedencia sobre th:value).
     */
    @GetMapping("/{id}/editar")
    public String formEditar(@PathVariable Long id, Model model) {
        Producto p = productoService.buscarPorId(id);
        if (p == null) return "redirect:/admin/productos";

        // Pre-rellenar el form con los datos existentes
        ProductoForm form = new ProductoForm();
        form.setNombre(p.getNombre());
        form.setDescripcion(p.getDescripcion());
        form.setPrecio(p.getPrecioUnitario());
        form.setDisponibilidad(p.getDisponibilidad());

        model.addAttribute("producto", p);
        model.addAttribute("productoForm", form);
        return "admin/producto-form";
    }

    @PostMapping("/{id}")
    public String actualizar(@PathVariable Long id,
                             @Valid @ModelAttribute ProductoForm form,
                             BindingResult errors, Model model,
                             RedirectAttributes ra) {
        if (errors.hasErrors()) {
            model.addAttribute("producto", productoService.buscarPorId(id));
            return "admin/producto-form";
        }
        try {
            productoService.actualizar(id, form);
            ra.addFlashAttribute("ok", "Producto actualizado correctamente.");
            return "redirect:/admin/productos";
        } catch (DataAccessException ex) {
            String msg = "Error al actualizar el producto.";
            if (ex.getCause() instanceof SQLException sql) {
                msg = "Error Oracle " + sql.getErrorCode() + ": " + sql.getMessage();
            }
            model.addAttribute("error", msg);
            model.addAttribute("producto", productoService.buscarPorId(id));
            return "admin/producto-form";
        }
    }

    @PostMapping("/{id}/stock")
    public String ajustarStock(@PathVariable Long id,
                               @RequestParam int delta,
                               RedirectAttributes ra) {
        try {
            productoService.ajustarStock(id, delta);
            ra.addFlashAttribute("ok", "Stock ajustado correctamente.");
        } catch (DataAccessException ex) {
            ra.addFlashAttribute("error", "Error al ajustar stock: " + ex.getMessage());
        }
        return "redirect:/admin/productos";
    }
}
