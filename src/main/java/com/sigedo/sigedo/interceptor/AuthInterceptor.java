package com.sigedo.sigedo.interceptor;

import com.sigedo.sigedo.model.Cuenta;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import org.springframework.stereotype.Component;
import org.springframework.web.servlet.HandlerInterceptor;

import java.util.Map;

/**
 * Interceptor que verifica la sesion del usuario y controla el acceso por rol.
 * Se registra en WebConfig para todas las rutas excepto /login y /registro.
 */
@Component
public class AuthInterceptor implements HandlerInterceptor {

    // Prefijos de URL y el rol requerido para acceder a ellos
    private static final Map<String, String> ROLE_MAP = Map.of(
            "/admin",       "ADMINISTRADOR",
            "/repartidor",  "REPARTIDOR",
            "/catalogo",    "CLIENTE",
            "/pedidos",     "CLIENTE"
    );

    @Override
    public boolean preHandle(HttpServletRequest request,
                             HttpServletResponse response,
                             Object handler) throws Exception {

        HttpSession session = request.getSession(false);

        // Sin sesion: redirigir al login
        if (session == null || session.getAttribute("usuario") == null) {
            response.sendRedirect(request.getContextPath() + "/login");
            return false;
        }

        Cuenta usuario = (Cuenta) session.getAttribute("usuario");
        String path = request.getRequestURI().replace(request.getContextPath(), "");

        // Verificar si la ruta requiere un rol especifico
        for (Map.Entry<String, String> entry : ROLE_MAP.entrySet()) {
            if (path.startsWith(entry.getKey())) {
                if (!entry.getValue().equals(usuario.getRol())) {
                    response.sendRedirect(request.getContextPath() + "/login");
                    return false;
                }
                break;
            }
        }

        return true;
    }
}
