package com.sigedo.sigedo.controller;

import com.sigedo.sigedo.model.Cuenta;
import com.sigedo.sigedo.model.dto.LoginRequest;
import com.sigedo.sigedo.model.dto.RegistroClienteRequest;
import com.sigedo.sigedo.service.AuthService;
import com.sigedo.sigedo.service.ClienteService;
import jakarta.servlet.http.HttpSession;
import jakarta.validation.Valid;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.dao.DataAccessException;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.validation.BindingResult;
import org.springframework.web.bind.annotation.*;

import java.sql.SQLException;

@Controller
public class AuthController {

    @Autowired
    private AuthService authService;

    @Autowired
    private ClienteService clienteService;

    /** Ruta raiz: redirige a login */
    @GetMapping("/")
    public String raiz() {
        return "redirect:/login";
    }

    // ── LOGIN ──────────────────────────────────────────────────────────────────

    @GetMapping("/login")
    public String loginForm(Model model, HttpSession session) {
        // Si ya hay sesion activa, redirigir segun rol
        if (session.getAttribute("usuario") != null) {
            Cuenta u = (Cuenta) session.getAttribute("usuario");
            return switch (u.getRol()) {
                case "ADMINISTRADOR" -> "redirect:/admin";
                case "REPARTIDOR"    -> "redirect:/repartidor/mis-entregas";
                default              -> "redirect:/catalogo";
            };
        }
        model.addAttribute("loginRequest", new LoginRequest());
        return "auth/login";
    }

    @PostMapping("/login")
    public String login(@Valid @ModelAttribute LoginRequest form,
                        BindingResult errors,
                        HttpSession session,
                        Model model) {
        if (errors.hasErrors()) return "auth/login";
        try {
            Cuenta usuario = authService.login(form.getUsername(), form.getPassword());
            session.setAttribute("usuario", usuario);
            return switch (usuario.getRol()) {
                case "ADMINISTRADOR" -> "redirect:/admin";
                case "REPARTIDOR"    -> "redirect:/repartidor/mis-entregas";
                default              -> "redirect:/catalogo";
            };
        } catch (DataAccessException ex) {
            model.addAttribute("error", "Usuario o contrasena incorrectos.");
            model.addAttribute("loginRequest", form);
            return "auth/login";
        }
    }

    @GetMapping("/logout")
    public String logout(HttpSession session) {
        session.invalidate();
        return "redirect:/login";
    }

    // ── REGISTRO ───────────────────────────────────────────────────────────────

    @GetMapping("/registro")
    public String registroForm(Model model) {
        model.addAttribute("registroForm", new RegistroClienteRequest());
        return "auth/registro";
    }

    @PostMapping("/registro")
    public String registrar(@Valid @ModelAttribute("registroForm") RegistroClienteRequest form,
                            BindingResult errors, Model model) {
        if (errors.hasErrors()) return "auth/registro";
        try {
            clienteService.registrar(form);
            return "redirect:/login?registrado=true";
        } catch (DataAccessException ex) {
            String mensaje = "Error al registrarse. Intenta de nuevo.";
            if (ex.getCause() instanceof SQLException sql) {
                mensaje = switch (sql.getErrorCode()) {
                    case 20003 -> "El nombre de usuario '" + form.getUsername() + "' ya esta en uso.";
                    case 20101 -> "El formato del telefono no es valido.";
                    default    -> "Error Oracle " + sql.getErrorCode() + ": " + sql.getMessage();
                };
            }
            model.addAttribute("error", mensaje);
            model.addAttribute("registroForm", form);
            return "auth/registro";
        }
    }
}
