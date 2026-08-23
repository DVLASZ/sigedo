package com.sigedo.sigedo.model.dto;

import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.util.List;

/**
 * Formulario para crear un pedido con uno o mas productos.
 */
@Data
public class PedidoForm {

    // Lista de lineas del pedido (producto + cantidad)
    private List<LineaPedido> lineas;

    @Data
    public static class LineaPedido {

        @NotNull(message = "Debe seleccionar un producto")
        private Long idProducto;

        @NotNull
        @Min(value = 1, message = "La cantidad minima es 1")
        private Integer cantidad;
    }
}
