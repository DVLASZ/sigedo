package com.sigedo.sigedo.model;

import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDate;

@Data
@NoArgsConstructor
public class Cliente {
    private Long idCliente;
    private String nombre;
    private String telefono;
    private String direccion;
    private String correo;
    private String cliEstado;      // activo | inactivo
    private LocalDate fechaRegistro;
}
