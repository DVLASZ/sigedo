package com.sigedo.sigedo.model;

import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
public class DireccionEntrega {
    private Long idDireccion;
    private Long idCliente;
    private String nombreCliente;  // de JOIN con CLIENTE
    private String calle;
    private String barrio;
    private String ciudad;
    private String departamento;
    private String referencia;
    private String activa;  // S | N
}
