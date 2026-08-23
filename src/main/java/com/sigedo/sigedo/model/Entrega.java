package com.sigedo.sigedo.model;

import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDate;

@Data
@NoArgsConstructor
public class Entrega {
    private Long idEntrega;
    private Long idPedido;
    private Long idRepartidor;
    private String nombreRepartidor;      // de JOIN con REPARTIDOR
    private Long idDireccion;
    private String direccionCompleta;     // de JOIN con DIRECCION_ENTREGA
    private String entEstado;            // PENDIENTE | EN_CAMINO | ENTREGADO | CANCELADO
    private String observaciones;
    private Integer intentos;
    private LocalDate fechaAsignacion;
    private LocalDate fechaEntrega;
}
