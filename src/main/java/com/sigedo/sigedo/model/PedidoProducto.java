package com.sigedo.sigedo.model;

import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;

@Data
@NoArgsConstructor
public class PedidoProducto {
    private Long idPedido;
    private Long idProducto;
    private String nombreProducto;    // de JOIN con PRODUCTO
    private Integer cantidad;
    private BigDecimal precioCaptura; // precio historico al momento del pedido
}
