unit bclCmn;

interface

const
 bclPlugin              : Pointer       = nil;

 bclAutoUseful          : Boolean       = False;
 bclUpdateUseful        : Boolean       = False;

 bclAutoBCL                             = $1000;
 bclUpdateBCL                           = $1001;
 bclFlush                               = $1002;

 bclBCLs                : String        = '';

 restNoBLIST            : Pointer       = nil;
 restNoSETAUTOBCL       : Pointer       = nil;
 restNoSETUPDATEBCL     : Pointer       = nil;

implementation

end.