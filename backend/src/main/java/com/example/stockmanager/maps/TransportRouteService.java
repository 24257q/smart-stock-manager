package com.example.stockmanager.maps;

import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.transport.TransportTask;
import com.example.stockmanager.transport.TransportTaskService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class TransportRouteService {

    private final TransportTaskService transportTaskService;
    private final DrivingRouteService drivingRouteService;

    public TransportRouteService(
            TransportTaskService transportTaskService,
            DrivingRouteService drivingRouteService) {
        this.transportTaskService = transportTaskService;
        this.drivingRouteService = drivingRouteService;
    }

    @Transactional(readOnly = true)
    public RouteResponse getRouteForTransport(Long transportTaskId, boolean refresh) {
        TransportTask task = transportTaskService.getAccessibleTaskEntity(transportTaskId);
        return computeRouteForTask(task, refresh);
    }

    public RouteResponse computeRouteForCoordinates(
            double originLat,
            double originLng,
            double destinationLat,
            double destinationLng,
            boolean refresh) {
        validateCoordinates(originLat, originLng, destinationLat, destinationLng);
        return drivingRouteService.computeOptimalRoute(
                originLat, originLng, destinationLat, destinationLng, refresh);
    }

    private RouteResponse computeRouteForTask(TransportTask task, boolean refresh) {
        Double originLat = task.getSourceWarehouse().getLatitude();
        Double originLng = task.getSourceWarehouse().getLongitude();

        Double destinationLat;
        Double destinationLng;

        if (task.getTaskType() == com.example.stockmanager.transport.TransportTaskType.CLIENT_DELIVERY) {
            destinationLat = task.getDeliveryLatitude();
            destinationLng = task.getDeliveryLongitude();
        } else {
            destinationLat = task.getDestinationWarehouse() != null
                    ? task.getDestinationWarehouse().getLatitude()
                    : null;
            destinationLng = task.getDestinationWarehouse() != null
                    ? task.getDestinationWarehouse().getLongitude()
                    : null;
        }

        validateCoordinates(originLat, originLng, destinationLat, destinationLng);

        return drivingRouteService.computeOptimalRoute(
                originLat, originLng, destinationLat, destinationLng, refresh);
    }

    private void validateCoordinates(
            Double originLat,
            Double originLng,
            Double destinationLat,
            Double destinationLng) {
        if (originLat == null
                || originLng == null
                || destinationLat == null
                || destinationLng == null) {
            throw new BadRequestException("Warehouse GPS coordinates are required to compute a route");
        }
    }
}
