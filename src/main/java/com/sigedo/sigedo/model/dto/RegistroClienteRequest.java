package com.sigedo.sigedo.model.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Data;

@Data
public class RegistroClienteRequest {

    @NotBlank(message = "El nombre es obligatorio")
    @Size(max = 100, message = "Maximo 100 caracteres")
    private String nombre;

    @Size(max = 20, message = "Maximo 20 caracteres")
    private String telefono;

    @Size(max = 200, message = "Maximo 200 caracteres")
    private String direccion;

    @Size(max = 100, message = "Maximo 100 caracteres")
    private String ciudad;

    @NotBlank(message = "El usuario es obligatorio")
    @Size(min = 4, max = 50, message = "Entre 4 y 50 caracteres")
    private String username;

    @NotBlank(message = "La contrasena es obligatoria")
    @Size(min = 6, max = 100, message = "Minimo 6 caracteres")
    private String password;
}
