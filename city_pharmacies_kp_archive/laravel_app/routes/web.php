<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\PharmacyDashboardController;
use App\Http\Controllers\MedItemController;
use App\Http\Controllers\OperationController;

Route::get('/', [PharmacyDashboardController::class, 'index'])->name('dashboard');
Route::resource('items', MedItemController::class)->only(['store']);

Route::post('/supplies', [OperationController::class, 'storeSupply'])->name('supplies.store');
Route::post('/receipts', [OperationController::class, 'storeReceipt'])->name('receipts.store');
Route::post('/reservations', [OperationController::class, 'storeReservation'])->name('reservations.store');
Route::post('/transfers', [OperationController::class, 'storeTransfer'])->name('transfers.store');
Route::post('/inventory-acts', [OperationController::class, 'createInventoryAct'])->name('inventory.create');
Route::post('/inventory-items/{invItem}/fact', [OperationController::class, 'updateFactQty'])->name('inventory.fact');
