package com.sigedo.sigedo.controller;

import com.sigedo.sigedo.service.RepartidorService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.dao.DataAccessException;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.*;

@Controller
@RequestMapping("/admin/repartidores")
public class RepartidorController {

    @Autowired
    private RepartidorService repartidorService;

    @GetMapping
    public String listar(Model model) {
        // listarConFecha usa query directa para incluir fecha_ingreso
        model.addAttribute("repartidores", repartidorService.listarConFecha());
        return "admin/repartidores";
    }

    @GetMapping("/nuevo")
    public String formNuevo(Model model) {
        model.addAttribute("tiposVehiculo", repartidorService.tiposVehiculo());
        return "admin/repartidor-form";
    }

    @PostMapping
    public String crear(@RequestParam String nombre,
                        @RequestParam String telefono,
                        @RequestParam String tipoVehiculo,
                        @RequestParam String username,
                        @RequestParam String password,
                        Model model) {
        try {
            repartidorService.registrar(nombre, telefono, tipoVehiculo, username, password);
            return "redirect:/admin/repartidores";
        } catch (DataAccessException ex) {
            model.addAttribute("error", "Error al registrar repartidor");
            model.addAttribute("tiposVehiculo", repartidorService.tiposVehiculo());
            return "admin/repartidor-form";
        }
    }

    @GetMapping("/{id}/editar")
    public String formEditar(@PathVariable Long id, Model model) {
        model.addAttribute("repartidor", repartidorService.buscarPorId(id));
        model.addAttribute("tiposVehiculo", repartidorService.tiposVehiculo());
        return "admin/repartidor-form";
    }

    @PostMapping("/{id}")
    public String actualizar(@PathVariable Long id,
                             @RequestParam String nombre,
                             @RequestParam String telefono,
                             @RequestParam String tipoVehiculo,
                             Model model) {
        try {
            repartidorService.actualizar(id, nombre, telefono, tipoVehiculo);
            return "redirect:/admin/repartidores";
        } catch (DataAccessException ex) {
            model.addAttribute("error", "Error al actualizar repartidor");
            return "admin/repartidor-form";
        }
    }
}
