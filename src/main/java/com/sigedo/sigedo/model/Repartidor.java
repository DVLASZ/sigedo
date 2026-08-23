package com.sigedo.sigedo.model;

import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDate;

@Data
@NoArgsConstructor
public class Repartidor {
    private Long idRepartidor;
    private String nombre;
    private String telefono;
    private String estadoLaboral;    // activo | inactivo
    private String estadoOperativo;  // DISPONIBLE | OCUPADO
    private String tipoVehiculo;     // FK a DOMINIO_TIPO_VEHICULO
    private LocalDate fechaIngreso;
}
