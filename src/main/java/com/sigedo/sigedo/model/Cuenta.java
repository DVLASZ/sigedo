package com.sigedo.sigedo.model;

import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Supertype del sistema de autenticacion.
 * Se almacena en HttpSession con la clave "usuario" tras el login.
 */
@Data
@NoArgsConstructor
public class Cuenta {
    private Long idCuenta;
    private String username;
    private String rol;           // CLIENTE | ADMINISTRADOR | REPARTIDOR
    private Long idCliente;       // null si no es CLIENTE
    private Long idRepartidor;    // null si no es REPARTIDOR
    private String nombreActor;   // nombre del cliente o repartidor asociado
}
