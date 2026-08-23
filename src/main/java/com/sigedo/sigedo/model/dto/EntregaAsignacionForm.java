package com.sigedo.sigedo.model.dto;

import jakarta.validation.constraints.NotNull;
import lombok.Data;

@Data
public class EntregaAsignacionForm {

    @NotNull(message = "Debe seleccionar un pedido")
    private Long idPedido;

    @NotNull(message = "Debe seleccionar un repartidor")
    private Long idRepartidor;
}
