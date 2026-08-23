package com.sigedo.sigedo.model;

import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;

@Data
@NoArgsConstructor
public class Producto {
    private Long idProducto;
    private String nombre;
    private String descripcion;
    private BigDecimal precioUnitario;
    private Integer disponibilidad;
    private Integer stockMinimo;
    private String activo;  // S | N
}
