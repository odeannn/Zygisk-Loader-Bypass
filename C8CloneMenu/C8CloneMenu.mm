// C8CloneMenu.mm
// Language: Objective-C++ (iOS 15.0+ arm64, ARC)
// UIKit 1:1 recreation of c8 menu + Thanos/IFix (HeroSkin_1..4.bytes + MetalGear + StableSystems_3)
// deployment & NSUserDefaults bridge for com.garena.game.kgvn (1.64.1).

#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <dispatch/dispatch.h>

// Mint-green accent (#5CD68D) and dark translucent surfaces matching c8
static UIColor *C8MintColor(void) {
    return [UIColor colorWithRed:0.361 green:0.839 blue:0.553 alpha:1.0];
}
static UIColor *C8PanelBg(void) {
    return [UIColor colorWithRed:0.105 green:0.108 blue:0.130 alpha:0.93];
}
static UIColor *C8CardBg(void) {
    return [UIColor colorWithRed:0.145 green:0.149 blue:0.178 alpha:0.95];
}
static UIColor *C8MutedText(void) {
    return [UIColor colorWithWhite:0.65 alpha:1.0];
}

// ============================================================================
// Payload Deployment: NSBundle/C8Resources -> Documents/Resources/1.64.1/
// ============================================================================
static void DeployBundledPatchesIfNeeded(BOOL forceOverwrite) {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *resRoot = [[NSBundle mainBundle].resourcePath stringByAppendingPathComponent:@"C8Resources"];
    if (![fm fileExistsAtPath:resRoot]) return;

    NSArray<NSString *> *docsPaths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    if (docsPaths.count == 0) return;

    NSString *verDir = [docsPaths.firstObject stringByAppendingPathComponent:@"Resources/1.64.1"];
    NSString *thanosDir = [verDir stringByAppendingPathComponent:@"Thanos"];
    [fm createDirectoryAtPath:thanosDir withIntermediateDirectories:YES attributes:nil error:nil];

    NSArray<NSString *> *thanosFiles = @[
        @"HeroSkin_1.bytes",
        @"HeroSkin_2.bytes",
        @"HeroSkin_3.bytes",
        @"HeroSkin_4.bytes"
    ];
    for (NSString *fname in thanosFiles) {
        NSString *src = [resRoot stringByAppendingPathComponent:fname];
        NSString *dst = [thanosDir stringByAppendingPathComponent:fname];
        if ([fm fileExistsAtPath:src] && (forceOverwrite || ![fm fileExistsAtPath:dst])) {
            [fm removeItemAtPath:dst error:nil];
            [fm copyItemAtPath:src toPath:dst error:nil];
        }
    }

    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    BOOL useMeoLua = [ud boolForKey:@"C8Clone.UseMeoLuaPkg"];
    if (useMeoLua) {
        NSArray<NSString *> *luaPkgs = @[@"MetalGear.pkg.bytes", @"StableSystems_3.pkg.bytes"];
        for (NSString *fname in luaPkgs) {
            NSString *src = [resRoot stringByAppendingPathComponent:fname];
            NSString *dst = [verDir stringByAppendingPathComponent:fname];
            if ([fm fileExistsAtPath:src] && (forceOverwrite || ![fm fileExistsAtPath:dst])) {
                [fm removeItemAtPath:dst error:nil];
                [fm copyItemAtPath:src toPath:dst error:nil];
            }
        }
    }
}

static void RestoreOriginalPatches(void) {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSArray<NSString *> *docsPaths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    if (docsPaths.count == 0) return;

    NSString *verDir = [docsPaths.firstObject stringByAppendingPathComponent:@"Resources/1.64.1"];
    NSString *thanosDir = [verDir stringByAppendingPathComponent:@"Thanos"];
    for (NSString *fname in @[@"HeroSkin_1.bytes", @"HeroSkin_2.bytes", @"HeroSkin_3.bytes", @"HeroSkin_4.bytes"]) {
        [fm removeItemAtPath:[thanosDir stringByAppendingPathComponent:fname] error:nil];
    }
    for (NSString *fname in @[@"MetalGear.pkg.bytes", @"StableSystems_3.pkg.bytes"]) {
        [fm removeItemAtPath:[verDir stringByAppendingPathComponent:fname] error:nil];
    }
}

// ============================================================================
// Custom c8-style Pill Toggle (ON / OFF)
// ============================================================================
@interface C8PillSwitch : UIControl
@property (nonatomic, assign) BOOL isOn;
@property (nonatomic, strong) UILabel *stateLabel;
@property (nonatomic, strong) UIView *thumbView;
@property (nonatomic, copy) void (^onChange)(BOOL isOn);
@end

@implementation C8PillSwitch

- (instancetype)initWithOn:(BOOL)on {
    self = [super initWithFrame:CGRectMake(0, 0, 74, 28)];
    if (self) {
        self.layer.cornerRadius = 14;
        self.clipsToBounds = YES;

        _stateLabel = [[UILabel alloc] init];
        _stateLabel.font = [UIFont boldSystemFontOfSize:11];
        _stateLabel.textColor = [UIColor whiteColor];
        _stateLabel.textAlignment = NSTextAlignmentCenter;
        [self addSubview:_stateLabel];

        _thumbView = [[UIView alloc] init];
        _thumbView.backgroundColor = [UIColor whiteColor];
        _thumbView.layer.cornerRadius = 11;
        _thumbView.userInteractionEnabled = NO;
        [self addSubview:_thumbView];

        [self addTarget:self action:@selector(handleTap) forControlEvents:UIControlEventTouchUpInside];
        [self setIsOn:on animated:NO];
    }
    return self;
}

- (void)handleTap {
    [self setIsOn:!_isOn animated:YES];
    if (self.onChange) self.onChange(_isOn);
}

- (void)setIsOn:(BOOL)isOn {
    [self setIsOn:isOn animated:NO];
}

- (void)setIsOn:(BOOL)isOn animated:(BOOL)animated {
    _isOn = isOn;
    void (^apply)(void) = ^{
        self.backgroundColor = isOn ? C8MintColor() : [UIColor colorWithWhite:0.25 alpha:1.0];
        self.stateLabel.text = isOn ? @"ON" : @"OFF";
        if (isOn) {
            self.thumbView.frame = CGRectMake(74 - 22 - 3, 3, 22, 22);
            self.stateLabel.frame = CGRectMake(6, 0, 40, 28);
        } else {
            self.thumbView.frame = CGRectMake(3, 3, 22, 22);
            self.stateLabel.frame = CGRectMake(28, 0, 40, 28);
        }
    };
    if (animated) {
        [UIView animateWithDuration:0.16 animations:apply];
    } else {
        apply();
    }
}
@end

// ============================================================================
// Main Menu Overlay Window (1:1 c8 layout)
// ============================================================================
@interface C8MenuController : NSObject
@property (nonatomic, strong) UIButton *floatingBtn;
@property (nonatomic, strong) UIView *backdropView;
@property (nonatomic, strong) UIView *modalView;
@property (nonatomic, strong) UIStackView *sidebarStack;
@property (nonatomic, strong) UIScrollView *contentScroll;
@property (nonatomic, strong) UIStackView *contentStack;
@property (nonatomic, strong) UITextField *nameField;
@property (nonatomic, strong) UIButton *scopeAllBtn;
@property (nonatomic, strong) UIButton *scopeSelfBtn;
@property (nonatomic, assign) NSInteger activeTab;
@property (nonatomic, strong) NSMutableArray<UIButton *> *tabButtons;
+ (instancetype)shared;
- (void)install;
- (void)toggleMenu;
- (void)buildModal;
- (void)refreshScopeButtons;
- (void)switchToTab:(NSInteger)tab;
- (void)addSectionHeader:(NSString *)title;
- (void)addSwitchRow:(NSString *)title key:(NSString *)key;
- (void)addSegmentRow:(NSString *)title key:(NSString *)key titles:(NSArray<NSString *> *)titles;
- (void)addSliderRow:(NSString *)title key:(NSString *)key min:(float)min max:(float)max def:(float)defVal;
- (void)addInfoRow:(NSString *)text;
- (void)addActionRow:(NSString *)title color:(UIColor *)color action:(void (^)(void))block;
@end

@implementation C8MenuController

+ (instancetype)shared {
    static C8MenuController *inst = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        inst = [[C8MenuController alloc] init];
    });
    return inst;
}

- (UIWindow *)activeWindow {
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if ([scene isKindOfClass:[UIWindowScene class]] &&
            scene.activationState == UISceneActivationStateForegroundActive) {
            UIWindowScene *ws = (UIWindowScene *)scene;
            for (UIWindow *w in ws.windows) {
                if (w.isKeyWindow) return w;
            }
            if (ws.windows.count > 0) return ws.windows.firstObject;
        }
    }
    return [UIApplication sharedApplication].windows.firstObject;
}

- (void)install {
    UIWindow *win = [self activeWindow];
    if (!win || self.floatingBtn) return;

    _tabButtons = [NSMutableArray array];

    // Floating toggle button
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
    btn.frame = CGRectMake(24, 90, 44, 44);
    btn.backgroundColor = [UIColor colorWithRed:0.11 green:0.12 blue:0.15 alpha:0.92];
    btn.layer.cornerRadius = 22;
    btn.layer.borderWidth = 1.5;
    btn.layer.borderColor = C8MintColor().CGColor;
    [btn setTitle:@"C8+" forState:UIControlStateNormal];
    [btn setTitleColor:C8MintColor() forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont boldSystemFontOfSize:13];
    [btn addTarget:self action:@selector(toggleMenu) forControlEvents:UIControlEventTouchUpInside];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(dragBtn:)];
    [btn addGestureRecognizer:pan];
    [win addSubview:btn];
    self.floatingBtn = btn;
}

- (void)dragBtn:(UIPanGestureRecognizer *)pan {
    UIView *v = pan.view;
    CGPoint delta = [pan translationInView:v.superview];
    v.center = CGPointMake(v.center.x + delta.x, v.center.y + delta.y);
    [pan setTranslation:CGPointMake(0, 0) inView:v.superview];
}

- (void)toggleMenu {
    if (self.backdropView && !self.backdropView.hidden) {
        self.backdropView.hidden = YES;
        return;
    }
    if (!self.backdropView) {
        [self buildModal];
    }
    self.backdropView.hidden = NO;
    UIWindow *win = [self activeWindow];
    [win bringSubviewToFront:self.backdropView];
    [win bringSubviewToFront:self.floatingBtn];
}

- (void)buildModal {
    UIWindow *win = [self activeWindow];
    if (!win) return;

    UIView *bg = [[UIView alloc] initWithFrame:win.bounds];
    bg.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    bg.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.35];
    [win addSubview:bg];
    self.backdropView = bg;

    CGFloat w = MIN(win.bounds.size.width * 0.78, 640);
    CGFloat h = MIN(win.bounds.size.height * 0.84, 370);
    UIView *modal = [[UIView alloc] initWithFrame:CGRectMake((win.bounds.size.width - w) * 0.5,
                                                             (win.bounds.size.height - h) * 0.5, w, h)];
    modal.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin |
                             UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    modal.backgroundColor = C8PanelBg();
    modal.layer.cornerRadius = 14;
    modal.layer.borderWidth = 1.0;
    modal.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.14].CGColor;
    modal.clipsToBounds = YES;
    [bg addSubview:modal];
    self.modalView = modal;

    // Top Header Bar
    UIView *topBar = [[UIView alloc] init];
    topBar.translatesAutoresizingMaskIntoConstraints = NO;
    [modal addSubview:topBar];

    UILabel *logoLbl = [[UILabel alloc] init];
    logoLbl.translatesAutoresizingMaskIntoConstraints = NO;
    logoLbl.text = @"  •••";
    logoLbl.textColor = [UIColor whiteColor];
    logoLbl.font = [UIFont boldSystemFontOfSize:16];
    [topBar addSubview:logoLbl];

    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    closeBtn.translatesAutoresizingMaskIntoConstraints = NO;
    closeBtn.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    closeBtn.layer.cornerRadius = 6;
    closeBtn.layer.borderWidth = 1;
    closeBtn.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.15].CGColor;
    [closeBtn setTitle:@"✕" forState:UIControlStateNormal];
    [closeBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    [closeBtn addTarget:self action:@selector(toggleMenu) forControlEvents:UIControlEventTouchUpInside];
    [topBar addSubview:closeBtn];

    // Bottom Bar (Thiết lập | Nhập tên... | Tất cả | Bản thân)
    UIView *bottomBar = [[UIView alloc] init];
    bottomBar.translatesAutoresizingMaskIntoConstraints = NO;
    bottomBar.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.22];
    [modal addSubview:bottomBar];

    UIButton *settingsBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    settingsBtn.translatesAutoresizingMaskIntoConstraints = NO;
    [settingsBtn setTitle:@"⚙ Thiết lập" forState:UIControlStateNormal];
    [settingsBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    settingsBtn.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    settingsBtn.tag = 6;
    [settingsBtn addTarget:self action:@selector(selectTab:) forControlEvents:UIControlEventTouchUpInside];
    [bottomBar addSubview:settingsBtn];

    UITextField *tf = [[UITextField alloc] init];
    tf.translatesAutoresizingMaskIntoConstraints = NO;
    tf.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.07];
    tf.layer.cornerRadius = 6;
    tf.layer.borderWidth = 0.8;
    tf.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.12].CGColor;
    tf.textColor = [UIColor whiteColor];
    tf.font = [UIFont systemFontOfSize:12];
    tf.textAlignment = NSTextAlignmentCenter;
    tf.attributedPlaceholder = [[NSAttributedString alloc] initWithString:@"Nhập tên / UID..."
                                                               attributes:@{NSForegroundColorAttributeName: C8MutedText()}];
    tf.text = [[NSUserDefaults standardUserDefaults] stringForKey:@"vitvang.Account.World"];
    [tf addTarget:self action:@selector(nameChanged:) forControlEvents:UIControlEventEditingDidEnd];
    [bottomBar addSubview:tf];
    self.nameField = tf;

    UIView *segWrap = [[UIView alloc] init];
    segWrap.translatesAutoresizingMaskIntoConstraints = NO;
    segWrap.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    segWrap.layer.cornerRadius = 13;
    segWrap.clipsToBounds = YES;
    [bottomBar addSubview:segWrap];

    UIButton *allBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    allBtn.translatesAutoresizingMaskIntoConstraints = NO;
    [allBtn setTitle:@"Tất cả" forState:UIControlStateNormal];
    allBtn.titleLabel.font = [UIFont boldSystemFontOfSize:11];
    allBtn.layer.cornerRadius = 13;
    [allBtn addTarget:self action:@selector(tapScopeAll) forControlEvents:UIControlEventTouchUpInside];
    [segWrap addSubview:allBtn];
    self.scopeAllBtn = allBtn;

    UIButton *selfBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    selfBtn.translatesAutoresizingMaskIntoConstraints = NO;
    [selfBtn setTitle:@"Bản thân" forState:UIControlStateNormal];
    selfBtn.titleLabel.font = [UIFont boldSystemFontOfSize:11];
    selfBtn.layer.cornerRadius = 13;
    [selfBtn addTarget:self action:@selector(tapScopeSelf) forControlEvents:UIControlEventTouchUpInside];
    [segWrap addSubview:selfBtn];
    self.scopeSelfBtn = selfBtn;
    [self refreshScopeButtons];

    // Left Sidebar
    UIScrollView *sideScroll = [[UIScrollView alloc] init];
    sideScroll.translatesAutoresizingMaskIntoConstraints = NO;
    sideScroll.showsVerticalScrollIndicator = NO;
    [modal addSubview:sideScroll];

    UIStackView *sideStack = [[UIStackView alloc] init];
    sideStack.translatesAutoresizingMaskIntoConstraints = NO;
    sideStack.axis = UILayoutConstraintAxisVertical;
    sideStack.spacing = 6;
    [sideScroll addSubview:sideStack];
    self.sidebarStack = sideStack;

    NSArray<NSDictionary *> *tabs = @[
        @{@"title": @"⌂  MAIN",   @"tag": @0},
        @{@"title": @"⌖  AIMBOT", @"tag": @1},
        @{@"title": @"👕  MODSKIN",@"tag": @2},
        @{@"title": @"↻  AUTO",   @"tag": @3},
        @{@"title": @"⚡ MACRO",  @"tag": @4},
        @{@"title": @"♪  Nhạc",   @"tag": @5},
    ];
    for (NSDictionary *t in tabs) {
        UIButton *tb = [UIButton buttonWithType:UIButtonTypeCustom];
        tb.tag = [t[@"tag"] integerValue];
        tb.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
        tb.contentEdgeInsets = UIEdgeInsetsMake(9, 12, 9, 12);
        tb.layer.cornerRadius = 7;
        tb.layer.borderWidth = 1.0;
        [tb setTitle:t[@"title"] forState:UIControlStateNormal];
        tb.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        [tb addTarget:self action:@selector(selectTab:) forControlEvents:UIControlEventTouchUpInside];
        [sideStack addArrangedSubview:tb];
        [self.tabButtons addObject:tb];
    }

    // Right Content Area
    UIScrollView *cScroll = [[UIScrollView alloc] init];
    cScroll.translatesAutoresizingMaskIntoConstraints = NO;
    [modal addSubview:cScroll];
    self.contentScroll = cScroll;

    UIStackView *cStack = [[UIStackView alloc] init];
    cStack.translatesAutoresizingMaskIntoConstraints = NO;
    cStack.axis = UILayoutConstraintAxisVertical;
    cStack.spacing = 10;
    [cScroll addSubview:cStack];
    self.contentStack = cStack;

    [NSLayoutConstraint activateConstraints:@[
        [topBar.topAnchor constraintEqualToAnchor:modal.topAnchor],
        [topBar.leadingAnchor constraintEqualToAnchor:modal.leadingAnchor],
        [topBar.trailingAnchor constraintEqualToAnchor:modal.trailingAnchor],
        [topBar.heightAnchor constraintEqualToConstant:40],

        [logoLbl.leadingAnchor constraintEqualToAnchor:topBar.leadingAnchor constant:16],
        [logoLbl.centerYAnchor constraintEqualToAnchor:topBar.centerYAnchor],

        [closeBtn.trailingAnchor constraintEqualToAnchor:topBar.trailingAnchor constant:-12],
        [closeBtn.centerYAnchor constraintEqualToAnchor:topBar.centerYAnchor],
        [closeBtn.widthAnchor constraintEqualToConstant:28],
        [closeBtn.heightAnchor constraintEqualToConstant:28],

        [bottomBar.bottomAnchor constraintEqualToAnchor:modal.bottomAnchor],
        [bottomBar.leadingAnchor constraintEqualToAnchor:modal.leadingAnchor],
        [bottomBar.trailingAnchor constraintEqualToAnchor:modal.trailingAnchor],
        [bottomBar.heightAnchor constraintEqualToConstant:44],

        [settingsBtn.leadingAnchor constraintEqualToAnchor:bottomBar.leadingAnchor constant:14],
        [settingsBtn.centerYAnchor constraintEqualToAnchor:bottomBar.centerYAnchor],

        [segWrap.trailingAnchor constraintEqualToAnchor:bottomBar.trailingAnchor constant:-14],
        [segWrap.centerYAnchor constraintEqualToAnchor:bottomBar.centerYAnchor],
        [segWrap.heightAnchor constraintEqualToConstant:26],
        [segWrap.widthAnchor constraintEqualToConstant:156],

        [allBtn.leadingAnchor constraintEqualToAnchor:segWrap.leadingAnchor],
        [allBtn.topAnchor constraintEqualToAnchor:segWrap.topAnchor],
        [allBtn.bottomAnchor constraintEqualToAnchor:segWrap.bottomAnchor],
        [allBtn.widthAnchor constraintEqualToAnchor:segWrap.widthAnchor multiplier:0.5],

        [selfBtn.trailingAnchor constraintEqualToAnchor:segWrap.trailingAnchor],
        [selfBtn.topAnchor constraintEqualToAnchor:segWrap.topAnchor],
        [selfBtn.bottomAnchor constraintEqualToAnchor:segWrap.bottomAnchor],
        [selfBtn.widthAnchor constraintEqualToAnchor:segWrap.widthAnchor multiplier:0.5],

        [tf.leadingAnchor constraintEqualToAnchor:settingsBtn.trailingAnchor constant:18],
        [tf.trailingAnchor constraintEqualToAnchor:segWrap.leadingAnchor constant:-14],
        [tf.centerYAnchor constraintEqualToAnchor:bottomBar.centerYAnchor],
        [tf.heightAnchor constraintEqualToConstant:28],

        [sideScroll.topAnchor constraintEqualToAnchor:topBar.bottomAnchor constant:4],
        [sideScroll.bottomAnchor constraintEqualToAnchor:bottomBar.topAnchor constant:-6],
        [sideScroll.leadingAnchor constraintEqualToAnchor:modal.leadingAnchor constant:12],
        [sideScroll.widthAnchor constraintEqualToConstant:124],

        [sideStack.topAnchor constraintEqualToAnchor:sideScroll.topAnchor],
        [sideStack.bottomAnchor constraintEqualToAnchor:sideScroll.bottomAnchor],
        [sideStack.leadingAnchor constraintEqualToAnchor:sideScroll.leadingAnchor],
        [sideStack.trailingAnchor constraintEqualToAnchor:sideScroll.trailingAnchor],
        [sideStack.widthAnchor constraintEqualToAnchor:sideScroll.widthAnchor],

        [cScroll.topAnchor constraintEqualToAnchor:topBar.bottomAnchor constant:4],
        [cScroll.bottomAnchor constraintEqualToAnchor:bottomBar.topAnchor constant:-6],
        [cScroll.leadingAnchor constraintEqualToAnchor:sideScroll.trailingAnchor constant:14],
        [cScroll.trailingAnchor constraintEqualToAnchor:modal.trailingAnchor constant:-14],

        [cStack.topAnchor constraintEqualToAnchor:cScroll.topAnchor],
        [cStack.bottomAnchor constraintEqualToAnchor:cScroll.bottomAnchor],
        [cStack.leadingAnchor constraintEqualToAnchor:cScroll.leadingAnchor],
        [cStack.trailingAnchor constraintEqualToAnchor:cScroll.trailingAnchor],
        [cStack.widthAnchor constraintEqualToAnchor:cScroll.widthAnchor],
    ]];

    [self switchToTab:0];
}

- (void)nameChanged:(UITextField *)tf {
    [[NSUserDefaults standardUserDefaults] setObject:(tf.text ?: @"") forKey:@"vitvang.Account.World"];
}

- (void)tapScopeAll {
    [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"C8Clone.ScopeAll"];
    [self refreshScopeButtons];
}
- (void)tapScopeSelf {
    [[NSUserDefaults standardUserDefaults] setBool:NO forKey:@"C8Clone.ScopeAll"];
    [self refreshScopeButtons];
}
- (void)refreshScopeButtons {
    BOOL all = [[NSUserDefaults standardUserDefaults] boolForKey:@"C8Clone.ScopeAll"];
    self.scopeAllBtn.backgroundColor = all ? C8MintColor() : [UIColor clearColor];
    [self.scopeAllBtn setTitleColor:(all ? [UIColor whiteColor] : C8MutedText()) forState:UIControlStateNormal];
    self.scopeSelfBtn.backgroundColor = !all ? C8MintColor() : [UIColor clearColor];
    [self.scopeSelfBtn setTitleColor:(!all ? [UIColor whiteColor] : C8MutedText()) forState:UIControlStateNormal];
}

- (void)selectTab:(UIButton *)sender {
    [self switchToTab:sender.tag];
}

- (void)switchToTab:(NSInteger)tab {
    self.activeTab = tab;
    for (UIButton *tb in self.tabButtons) {
        BOOL sel = (tb.tag == tab);
        tb.backgroundColor = sel ? [C8MintColor() colorWithAlphaComponent:0.16] : C8CardBg();
        tb.layer.borderColor = sel ? C8MintColor().CGColor : [UIColor colorWithWhite:1.0 alpha:0.08].CGColor;
        [tb setTitleColor:(sel ? [UIColor whiteColor] : C8MutedText()) forState:UIControlStateNormal];
    }

    for (UIView *v in self.contentStack.arrangedSubviews) {
        [self.contentStack removeArrangedSubview:v];
        [v removeFromSuperview];
    }

    if (tab == 0) {
        [self addSectionHeader:@"Hiển thị"];
        [self addSwitchRow:@"Hack Map (ESP đối thủ)" key:@"__ifxEnemyEspEnabledV1"];
        [self addSwitchRow:@"ESP Minimap Quái / Rồng" key:@"vitvang.MinimapQuai.R45M2.Wanted."];
        [self addSwitchRow:@"Hồ sơ hai đội" key:@"vitduck.Profile.Enabled.R24"];
        [self addSwitchRow:@"Rank đối thủ" key:@"vitduck.Rank.R19."];
        [self addSliderRow:@"Cam xa" key:@"__ifxChatCameraV1" min:0.0 max:2.0 def:0.65];
        [self addSwitchRow:@"Theo dõi tố cáo" key:@"vitduck.CheckTo.R15."];
    } else if (tab == 1) {
        [self addSectionHeader:@"Đường ngắm (AIM)"];
        [self addSwitchRow:@"Hiện nút AIM / Đường ngắm" key:@"iFix.AIM.Enabled.v1"];
        [self addSegmentRow:@"Kiểu đường ngắm" key:@"iFix.AIM.DrawMode.v1" titles:@[@"1", @"2"]];
    } else if (tab == 2) {
        [self addSectionHeader:@"Mod Skin & Gói Thanos"];
        [self addSwitchRow:@"Full Skin (Client)" key:@"vitduck.FullSkin.Enabled.R28"];
        [self addSwitchRow:@"Dùng thêm gói Lua Mèo (@DucThaiAOV)" key:@"C8Clone.UseMeoLuaPkg"];
    } else if (tab == 3) {
        [self addSectionHeader:@"Tự động (Auto)"];
        [self addSwitchRow:@"Tự Trừng Trị (Auto Smite)" key:@"iFix.AutoSmite.Enabled.v1"];
        [self addSegmentRow:@"Mục tiêu Trừng Trị" key:@"iFix.AutoSmite.TargetMode.v1" titles:@[@"1", @"2"]];
        [self addSwitchRow:@"Auto Ban/Pick (AutoBP)" key:@"iFix.AutoBP.Enabled.v1"];
    } else if (tab == 4) {
        [self addSectionHeader:@"Macro & Nút nhanh"];
        [self addSwitchRow:@"Bán / Đổi đồ nhanh (BUY)" key:@"vitduck.QuickEquip.Enabled.R33"];
    } else if (tab == 5) {
        [self addSectionHeader:@"Nhạc & Âm thanh"];
        [self addInfoRow:@"Dùng chung âm thanh gốc của game"];
    } else {
        [self addSectionHeader:@"Thiết lập gói Thanos / IFix"];
        [self addActionRow:@"Cài lại file HeroSkin_1..4.bytes (Force)" color:C8MintColor() action:^{
            DeployBundledPatchesIfNeeded(YES);
        }];
        [self addActionRow:@"Khôi phục gốc (Xóa file đã chép)" color:[UIColor systemRedColor] action:^{
            RestoreOriginalPatches();
        }];
    }
}

- (void)addSectionHeader:(NSString *)title {
    UIView *row = [[UIView alloc] init];
    row.translatesAutoresizingMaskIntoConstraints = NO;
    [row.heightAnchor constraintEqualToConstant:24].active = YES;

    UIView *bar = [[UIView alloc] initWithFrame:CGRectMake(0, 4, 3, 16)];
    bar.backgroundColor = C8MintColor();
    bar.layer.cornerRadius = 1.5;
    [row addSubview:bar];

    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(10, 0, 300, 24)];
    lbl.text = title;
    lbl.textColor = [UIColor whiteColor];
    lbl.font = [UIFont boldSystemFontOfSize:14];
    [row addSubview:lbl];

    [self.contentStack addArrangedSubview:row];
}

- (void)addSwitchRow:(NSString *)title key:(NSString *)key {
    UIView *row = [[UIView alloc] init];
    row.translatesAutoresizingMaskIntoConstraints = NO;
    row.backgroundColor = C8CardBg();
    row.layer.cornerRadius = 8;
    [row.heightAnchor constraintEqualToConstant:40].active = YES;

    UILabel *lbl = [[UILabel alloc] init];
    lbl.translatesAutoresizingMaskIntoConstraints = NO;
    lbl.text = title;
    lbl.textColor = [UIColor whiteColor];
    lbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    [row addSubview:lbl];

    BOOL cur = [[NSUserDefaults standardUserDefaults] boolForKey:key];
    C8PillSwitch *sw = [[C8PillSwitch alloc] initWithOn:cur];
    sw.translatesAutoresizingMaskIntoConstraints = NO;
    sw.onChange = ^(BOOL isOn) {
        [[NSUserDefaults standardUserDefaults] setBool:isOn forKey:key];
    };
    [row addSubview:sw];

    [NSLayoutConstraint activateConstraints:@[
        [lbl.leadingAnchor constraintEqualToAnchor:row.leadingAnchor constant:12],
        [lbl.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
        [sw.trailingAnchor constraintEqualToAnchor:row.trailingAnchor constant:-10],
        [sw.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
        [sw.widthAnchor constraintEqualToConstant:74],
        [sw.heightAnchor constraintEqualToConstant:28],
    ]];
    [self.contentStack addArrangedSubview:row];
}

- (void)addSegmentRow:(NSString *)title key:(NSString *)key titles:(NSArray<NSString *> *)titles {
    UIView *row = [[UIView alloc] init];
    row.translatesAutoresizingMaskIntoConstraints = NO;
    row.backgroundColor = C8CardBg();
    row.layer.cornerRadius = 8;
    [row.heightAnchor constraintEqualToConstant:40].active = YES;

    UILabel *lbl = [[UILabel alloc] init];
    lbl.translatesAutoresizingMaskIntoConstraints = NO;
    lbl.text = title;
    lbl.textColor = [UIColor whiteColor];
    lbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    [row addSubview:lbl];

    UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:titles];
    seg.translatesAutoresizingMaskIntoConstraints = NO;
    seg.selectedSegmentTintColor = C8MintColor();
    seg.backgroundColor = [UIColor colorWithWhite:0.22 alpha:1.0];
    NSInteger val = [[NSUserDefaults standardUserDefaults] integerForKey:key];
    seg.selectedSegmentIndex = (val >= 0 && val < (NSInteger)titles.count) ? val : 0;
    [seg setTitleTextAttributes:@{NSForegroundColorAttributeName: [UIColor whiteColor]} forState:UIControlStateNormal];
    objc_setAssociatedObject(seg, "prefKey", key, OBJC_ASSOCIATION_COPY_NONATOMIC);
    [seg addTarget:self action:@selector(segmentChanged:) forControlEvents:UIControlEventValueChanged];
    [row addSubview:seg];

    [NSLayoutConstraint activateConstraints:@[
        [lbl.leadingAnchor constraintEqualToAnchor:row.leadingAnchor constant:12],
        [lbl.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
        [seg.trailingAnchor constraintEqualToAnchor:row.trailingAnchor constant:-10],
        [seg.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
        [seg.widthAnchor constraintEqualToConstant:110],
        [seg.heightAnchor constraintEqualToConstant:28],
    ]];
    [self.contentStack addArrangedSubview:row];
}

- (void)segmentChanged:(UISegmentedControl *)seg {
    NSString *key = objc_getAssociatedObject(seg, "prefKey");
    if (key) {
        [[NSUserDefaults standardUserDefaults] setInteger:seg.selectedSegmentIndex forKey:key];
    }
}

- (void)addSliderRow:(NSString *)title key:(NSString *)key min:(float)min max:(float)max def:(float)defVal {
    UIView *row = [[UIView alloc] init];
    row.translatesAutoresizingMaskIntoConstraints = NO;
    row.backgroundColor = C8CardBg();
    row.layer.cornerRadius = 8;
    [row.heightAnchor constraintEqualToConstant:62].active = YES;

    UILabel *lbl = [[UILabel alloc] init];
    lbl.translatesAutoresizingMaskIntoConstraints = NO;
    lbl.text = title;
    lbl.textColor = [UIColor whiteColor];
    lbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    [row addSubview:lbl];

    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    float cur = ([ud objectForKey:key] != nil) ? [ud floatForKey:key] : defVal;

    UILabel *valLbl = [[UILabel alloc] init];
    valLbl.translatesAutoresizingMaskIntoConstraints = NO;
    valLbl.text = [NSString stringWithFormat:@"%.2f", cur];
    valLbl.textColor = [UIColor whiteColor];
    valLbl.font = [UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightSemibold];
    [row addSubview:valLbl];

    UISlider *slider = [[UISlider alloc] init];
    slider.translatesAutoresizingMaskIntoConstraints = NO;
    slider.minimumValue = min;
    slider.maximumValue = max;
    slider.value = cur;
    slider.minimumTrackTintColor = C8MintColor();
    slider.maximumTrackTintColor = [UIColor colorWithWhite:0.35 alpha:1.0];
    objc_setAssociatedObject(slider, "prefKey", key, OBJC_ASSOCIATION_COPY_NONATOMIC);
    objc_setAssociatedObject(slider, "valLbl", valLbl, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [slider addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
    [row addSubview:slider];

    [NSLayoutConstraint activateConstraints:@[
        [lbl.leadingAnchor constraintEqualToAnchor:row.leadingAnchor constant:12],
        [lbl.topAnchor constraintEqualToAnchor:row.topAnchor constant:8],
        [valLbl.trailingAnchor constraintEqualToAnchor:row.trailingAnchor constant:-12],
        [valLbl.topAnchor constraintEqualToAnchor:row.topAnchor constant:8],
        [slider.leadingAnchor constraintEqualToAnchor:row.leadingAnchor constant:12],
        [slider.trailingAnchor constraintEqualToAnchor:row.trailingAnchor constant:-12],
        [slider.bottomAnchor constraintEqualToAnchor:row.bottomAnchor constant:-6],
    ]];
    [self.contentStack addArrangedSubview:row];
}

- (void)sliderChanged:(UISlider *)slider {
    NSString *key = objc_getAssociatedObject(slider, "prefKey");
    UILabel *valLbl = objc_getAssociatedObject(slider, "valLbl");
    if (valLbl) valLbl.text = [NSString stringWithFormat:@"%.2f", slider.value];
    if (key) [[NSUserDefaults standardUserDefaults] setFloat:slider.value forKey:key];
}

- (void)addInfoRow:(NSString *)text {
    UILabel *lbl = [[UILabel alloc] init];
    lbl.text = text;
    lbl.textColor = C8MutedText();
    lbl.font = [UIFont systemFontOfSize:13];
    [self.contentStack addArrangedSubview:lbl];
}

- (void)addActionRow:(NSString *)title color:(UIColor *)color action:(void (^)(void))block {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.translatesAutoresizingMaskIntoConstraints = NO;
    [btn.heightAnchor constraintEqualToConstant:38].active = YES;
    btn.backgroundColor = [color colorWithAlphaComponent:0.18];
    btn.layer.cornerRadius = 8;
    btn.layer.borderWidth = 1;
    btn.layer.borderColor = color.CGColor;
    [btn setTitle:title forState:UIControlStateNormal];
    [btn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont boldSystemFontOfSize:12];
    objc_setAssociatedObject(btn, "actionBlock", block, OBJC_ASSOCIATION_COPY_NONATOMIC);
    [btn addTarget:self action:@selector(runAction:) forControlEvents:UIControlEventTouchUpInside];
    [self.contentStack addArrangedSubview:btn];
}

- (void)runAction:(UIButton *)btn {
    void (^block)(void) = objc_getAssociatedObject(btn, "actionBlock");
    if (block) block();
}

@end

// ============================================================================
// Constructor Entry
// ============================================================================
__attribute__((constructor))
static void C8CloneMenuEntry(void) {
    DeployBundledPatchesIfNeeded(NO);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [[C8MenuController shared] install];
    });
}
