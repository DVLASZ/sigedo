package com.sigedo.sigedo.controller;

import com.sigedo.sigedo.service.ProductoService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;

@Controller
@RequestMapping("/catalogo")
public class CatalogoController {

    @Autowired
    private ProductoService productoService;

    @GetMapping
    public String index(Model model) {
        model.addAttribute("productos", productoService.catalogo());
        return "catalogo/index";
    }
}
