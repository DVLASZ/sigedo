package com.sigedo.sigedo.model;

import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
public class DominioTipoVehiculo {
    private String tipo;
    private String descripcion;
    private String activo;  // S | N
}
