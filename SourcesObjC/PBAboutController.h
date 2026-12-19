#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

@interface PBAboutController : NSObject

/// Se invoca después de copiar el diagnóstico al portapapeles para que la app
/// no lo capture en su propio historial.
@property (nonatomic, copy, nullable) void (^onCopyDiagnostics)(void);
/// Se invoca al pulsar «Buscar actualizaciones…».
@property (nonatomic, copy, nullable) void (^onCheckForUpdates)(void);

- (void)show;

@end

NS_ASSUME_NONNULL_END
